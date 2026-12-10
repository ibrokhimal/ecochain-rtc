//! The backend on a free port with a real database, a fake login system and,
//! unless a test brings a real one, a fake RTC server.
#![allow(dead_code)]

use axum::{
    extract::{Path, State},
    http::{HeaderMap, StatusCode},
    response::{IntoResponse, Response},
    routing::{delete, get},
    Json, Router,
};
use base64::{engine::general_purpose::URL_SAFE_NO_PAD, Engine};
use ecochain_meet_backend::{config::Config, http, unix_now, App};
use jsonwebtoken::{encode, Algorithm, EncodingKey, Header};
use p256::{elliptic_curve::sec1::ToEncodedPoint, pkcs8::EncodePrivateKey};
use rsa::{pkcs1::EncodeRsaPrivateKey, traits::PublicKeyParts};
use serde_json::{json, Value};
use sqlx::PgPool;
use std::{
    collections::{HashMap, HashSet},
    net::SocketAddr,
    sync::{Arc, LazyLock, Mutex},
};
use uuid::Uuid;

pub const RTC_SECRET: &str = "integration-secret-integration-secret";
pub const RTC_ADMIN: &str = "integration-admin-key";

pub struct Key {
    pub kid: &'static str,
    pub alg: Algorithm,
    pub private: EncodingKey,
    pub jwk: Value,
}

fn rsa_key(kid: &'static str) -> Key {
    let key = rsa::RsaPrivateKey::new(&mut rand::rngs::OsRng, 2048).unwrap();
    let text = |n: &rsa::BigUint| URL_SAFE_NO_PAD.encode(n.to_bytes_be());
    Key {
        kid,
        alg: Algorithm::RS256,
        jwk: json!({"kty": "RSA", "use": "sig", "alg": "RS256", "kid": kid, "n": text(key.n()), "e": text(key.e())}),
        private: EncodingKey::from_rsa_der(key.to_pkcs1_der().unwrap().as_bytes()),
    }
}

pub static RSA: LazyLock<Key> = LazyLock::new(|| rsa_key("rsa-1"));
/// Not published until a test does so.
pub static NEXT_RSA: LazyLock<Key> = LazyLock::new(|| rsa_key("rsa-2"));
pub static EC: LazyLock<Key> = LazyLock::new(|| {
    let key = p256::SecretKey::random(&mut rand::rngs::OsRng);
    let point = key.public_key().to_encoded_point(false);
    let text = |part: Option<&p256::FieldBytes>| URL_SAFE_NO_PAD.encode(part.unwrap());
    Key {
        kid: "ec-1",
        alg: Algorithm::ES256,
        jwk: json!({"kty": "EC", "crv": "P-256", "use": "sig", "alg": "ES256", "kid": "ec-1",
                    "x": text(point.x()), "y": text(point.y())}),
        private: EncodingKey::from_ec_der(key.to_pkcs8_der().unwrap().as_bytes()),
    }
});

#[derive(Default)]
pub struct FakeOidc {
    pub keys: Vec<Value>,
    pub down: bool,
    pub fetches: usize,
}

#[derive(Default)]
pub struct FakeRtc {
    pub rooms: HashSet<String>,
    pub ended: HashSet<String>,
    /// Bodies of `POST /v1/rooms`.
    pub created: Vec<Value>,
    /// Answer everything with this.
    pub broken: Option<(u16, Value)>,
    /// Every room is reported as ended.
    pub all_ended: bool,
}

impl FakeRtc {
    /// What the host's "end for everyone" does.
    pub fn host_ends(&mut self, room: &str) {
        self.rooms.remove(room);
        self.ended.insert(room.into());
    }
}

async fn listen(router: Router) -> String {
    let listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
    let address = listener.local_addr().unwrap();
    let service = router.into_make_service_with_connect_info::<SocketAddr>();
    tokio::spawn(async move { axum::serve(listener, service).await.unwrap() });
    format!("http://{address}")
}

async fn fake_oidc(state: Arc<Mutex<FakeOidc>>) -> String {
    async fn discovery(headers: HeaderMap) -> Json<Value> {
        let issuer = format!("http://{}", headers["host"].to_str().unwrap());
        Json(json!({"issuer": issuer, "jwks_uri": format!("{issuer}/keys")}))
    }
    async fn keys(State(state): State<Arc<Mutex<FakeOidc>>>) -> Response {
        let mut state = state.lock().unwrap();
        state.fetches += 1;
        if state.down {
            return StatusCode::BAD_GATEWAY.into_response();
        }
        Json(json!({"keys": state.keys})).into_response()
    }
    listen(
        Router::new()
            .route("/.well-known/openid-configuration", get(discovery))
            .route("/keys", get(keys))
            .with_state(state),
    )
    .await
}

type Rtc = State<Arc<Mutex<FakeRtc>>>;

fn refused(state: &FakeRtc, headers: &HeaderMap) -> Option<Response> {
    if headers["authorization"] != format!("Bearer {RTC_ADMIN}") {
        return Some(StatusCode::UNAUTHORIZED.into_response());
    }
    let (status, body) = state.broken.clone()?;
    Some((StatusCode::from_u16(status).unwrap(), Json(body)).into_response())
}

async fn fake_rtc(state: Arc<Mutex<FakeRtc>>) -> String {
    async fn create(State(state): Rtc, headers: HeaderMap, Json(body): Json<Value>) -> Response {
        let mut state = state.lock().unwrap();
        if let Some(response) = refused(&state, &headers) {
            return response;
        }
        let room = body["room_id"].as_str().unwrap().to_owned();
        state.created.push(body);
        if state.all_ended || state.ended.contains(&room) {
            (StatusCode::CONFLICT, Json(json!({"code": "room_ended"}))).into_response()
        } else if !state.rooms.insert(room) {
            (StatusCode::CONFLICT, Json(json!({"code": "room_exists"}))).into_response()
        } else {
            (StatusCode::CREATED, Json(json!({}))).into_response()
        }
    }
    async fn list(State(state): Rtc, headers: HeaderMap) -> Response {
        let state = state.lock().unwrap();
        refused(&state, &headers).unwrap_or_else(|| {
            let rooms: Vec<_> = state.rooms.iter().map(|r| json!({"room_id": r})).collect();
            Json(json!({"rooms": rooms})).into_response()
        })
    }
    async fn end(State(state): Rtc, headers: HeaderMap, Path(id): Path<String>) -> Response {
        let mut state = state.lock().unwrap();
        refused(&state, &headers).unwrap_or_else(|| {
            state.host_ends(&id);
            StatusCode::NO_CONTENT.into_response()
        })
    }
    listen(
        Router::new()
            .route("/v1/rooms", get(list).post(create))
            .route("/v1/rooms/{id}", delete(end))
            .with_state(state),
    )
    .await
}

pub struct Backend {
    pub app: Arc<App>,
    pub url: String,
    pub issuer: String,
    pub oidc: Arc<Mutex<FakeOidc>>,
    pub rtc: Arc<Mutex<FakeRtc>>,
    http: reqwest::Client,
}

#[derive(Debug)]
pub struct Answer {
    pub status: u16,
    pub headers: HeaderMap,
    pub body: Value,
}

impl Answer {
    #[track_caller]
    pub fn ok(self) -> Value {
        assert!((200..300).contains(&self.status), "{self:?}");
        self.body
    }

    #[track_caller]
    pub fn fails(&self, status: u16, code: &str) {
        let got = (self.status, self.body["error"]["code"].as_str());
        assert_eq!(got, (status, Some(code)), "{self:?}");
        assert!(self.body["error"]["message"].is_string());
    }
}

/// Organization `acme` and `other` exist.
pub async fn start(db: PgPool) -> Backend {
    start_with(db, "", "", None).await
}

/// `top` goes to the top of the configuration, `bottom` to its end.
pub async fn start_with(db: PgPool, top: &str, bottom: &str, rtc_url: Option<String>) -> Backend {
    let _ = tracing_subscriber::fmt()
        .with_env_filter(std::env::var("RUST_LOG").unwrap_or_else(|_| "off".into()))
        .with_test_writer()
        .try_init();
    let oidc = Arc::new(Mutex::new(FakeOidc {
        // Key types this backend does not know must not matter.
        keys: vec![
            json!({"kty": "XYZ", "kid": "odd"}),
            RSA.jwk.clone(),
            EC.jwk.clone(),
        ],
        ..Default::default()
    }));
    let rtc = Arc::<Mutex<FakeRtc>>::default();
    let issuer = fake_oidc(oidc.clone()).await;
    let rtc_url = match rtc_url {
        Some(url) => url,
        None => fake_rtc(rtc.clone()).await,
    };
    let rtc_ws = rtc_url.replacen("http", "ws", 1);
    let config = Config::parse(&format!(
        r#"
mode = "development"
public_meet_url = "https://meet.test"
{top}
[http]
bind = "127.0.0.1:0"
trusted_proxies = ["127.0.0.1"]
[database]
url = "unused"
[oidc]
issuer = "{issuer}"
audience = "ecochain-meet"
[[rtc_servers]]
id = "rtc1"
public_url = "{rtc_ws}/v1/rtc"
admin_url = "{rtc_url}"
issuer = "ecochain-test"
token_secret = "{RTC_SECRET}"
admin_key = "{RTC_ADMIN}"
{bottom}
"#
    ))
    .unwrap();
    let app = Arc::new(App::new(config, db).unwrap());
    let url = listen(http::router(app.clone())).await;
    let backend = Backend {
        app,
        url,
        issuer,
        oidc,
        rtc,
        http: reqwest::Client::new(),
    };
    backend.tenant("acme").await;
    if !top.contains("single_tenant") {
        backend.tenant("other").await;
    }
    backend
}

impl Backend {
    pub async fn tenant(&self, external_id: &str) {
        self.sql(&format!(
            "INSERT INTO tenants (id, external_id, name) VALUES ('{}', '{external_id}', 'T')",
            Uuid::new_v4()
        ))
        .await;
    }

    pub async fn sql(&self, sql: &str) -> u64 {
        sqlx::query(sql)
            .execute(&self.app.db)
            .await
            .unwrap()
            .rows_affected()
    }

    pub async fn count(&self, sql: &str) -> i64 {
        sqlx::query_scalar(sql)
            .fetch_one(&self.app.db)
            .await
            .unwrap()
    }

    pub fn claims(&self, subject: &str) -> Value {
        json!({
            "iss": self.issuer, "aud": ["ecochain-meet", "account"], "sub": subject,
            "name": format!("Name of {subject}"), "org_id": "acme", "access": ["meet"],
            "exp": unix_now() + 300, "iat": unix_now(),
        })
    }

    /// A token of an `acme` employee with some claims changed; `null` removes.
    pub fn login_as(&self, subject: &str, changes: Value) -> String {
        let mut claims = self.claims(subject);
        for (name, value) in changes.as_object().unwrap() {
            match value {
                Value::Null => drop(claims.as_object_mut().unwrap().remove(name)),
                value => claims[name] = value.clone(),
            }
        }
        sign(&RSA, &claims)
    }

    pub fn login(&self, subject: &str) -> String {
        self.login_as(subject, json!({}))
    }

    pub async fn call(
        &self,
        method: &str,
        path: &str,
        headers: &[(&str, &str)],
        body: impl Into<reqwest::Body>,
    ) -> Answer {
        let mut request = self
            .http
            .request(method.parse().unwrap(), format!("{}{path}", self.url))
            .body(body);
        for (name, value) in headers {
            request = request.header(*name, *value);
        }
        let response = request.send().await.unwrap();
        Answer {
            status: response.status().as_u16(),
            headers: response.headers().clone(),
            body: response.json().await.unwrap_or(Value::Null),
        }
    }

    pub async fn send(&self, method: &str, path: &str, login: Option<&str>, body: Value) -> Answer {
        let authorization = login.map(|token| format!("Bearer {token}"));
        let headers: Vec<_> = authorization
            .iter()
            .map(|v| ("authorization", v.as_str()))
            .collect();
        self.call(method, path, &headers, body.to_string()).await
    }

    pub async fn create(&self, login: &str, changes: Value) -> Answer {
        let mut body = json!({"title": "Yig‘ilish"});
        body.as_object_mut()
            .unwrap()
            .extend(changes.as_object().unwrap().clone());
        self.send("POST", "/api/meetings", Some(login), body).await
    }

    /// Creates a meeting of the employee `owner`; returns its id and code.
    pub async fn meeting(&self, changes: Value) -> (String, String) {
        let body = self.create(&self.login("owner"), changes).await.ok();
        (body["id"].as_str().unwrap().into(), code_of(&body))
    }

    pub async fn join(&self, code: &str, login: Option<&str>) -> Answer {
        let body = match login {
            Some(_) => json!({"code": code}),
            None => json!({"code": code, "name": "Aziz"}),
        };
        self.send("POST", "/api/meetings/join", login, body).await
    }

    pub async fn refresh(&self, joined: &Value, login: Option<&str>) -> Answer {
        let body = json!({"rejoin_key": joined["rejoin_key"]});
        self.send("POST", "/api/meetings/token", login, body).await
    }
}

pub fn code_of(body: &Value) -> String {
    body["url"]
        .as_str()
        .unwrap()
        .rsplit('/')
        .next()
        .unwrap()
        .into()
}

pub fn sign(key: &Key, claims: &Value) -> String {
    let mut header = Header::new(key.alg);
    header.kid = Some(key.kid.into());
    encode(&header, claims, &key.private).unwrap()
}

/// Claims of an RTC token, checked by the RTC server's own code.
#[track_caller]
pub fn rtc_claims(token: &Value) -> HashMap<String, Value> {
    use ecochain_rtc_server::{auth, config::Secret};
    let claims = auth::verify(
        token.as_str().unwrap(),
        &Secret::new(RTC_SECRET),
        "ecochain-test",
        auth::unix_now(),
    )
    .unwrap();
    serde_json::from_value(serde_json::to_value(claims).unwrap()).unwrap()
}
