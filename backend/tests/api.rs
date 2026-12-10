//! The API with a real database, a fake login system and a fake RTC server.

mod common;

use common::*;
use ecochain_meet_backend::{
    sweep::{sweep, IDLE_SECS},
    unix_now,
};
use jsonwebtoken::{encode, EncodingKey, Header};
use serde_json::{json, Value};
use sqlx::PgPool;

fn room(joined: &Value) -> String {
    rtc_claims(&joined["rtc"]["token"])["room"]
        .as_str()
        .unwrap()
        .into()
}

// Service

#[sqlx::test]
async fn health_and_unknown_paths(db: PgPool) {
    let b = start(db).await;
    assert_eq!(b.call("GET", "/healthz", &[], "").await.status, 200);
    assert_eq!(b.call("GET", "/readyz", &[], "").await.status, 200);
    b.call("GET", "/nope", &[], "")
        .await
        .fails(404, "not_found");
    b.sql("DROP TABLE tenants CASCADE").await;
    assert_eq!(b.call("GET", "/readyz", &[], "").await.status, 503);
}

#[sqlx::test]
async fn broken_bodies_get_a_json_error(db: PgPool) {
    let b = start(db).await;
    for path in ["/api/meetings/join", "/api/meetings/token"] {
        b.call("POST", path, &[], "{")
            .await
            .fails(400, "bad_request");
        b.call("POST", path, &[], "{}")
            .await
            .fails(400, "bad_request");
        b.call("POST", path, &[], "x".repeat(20_000))
            .await
            .fails(400, "bad_request");
    }
}

// Employee tokens

#[sqlx::test]
async fn both_signature_algorithms_are_accepted(db: PgPool) {
    let b = start(db).await;
    for key in [&*RSA, &*EC] {
        let token = sign(key, &b.claims("u"));
        assert_eq!(b.create(&token, json!({})).await.status, 201);
    }
    assert_eq!(b.oidc.lock().unwrap().fetches, 1, "keys are cached");
}

#[sqlx::test]
async fn bad_tokens_are_refused(db: PgPool) {
    let b = start(db).await;
    let now = unix_now();
    let mut tokens = vec![
        ("garbage", "abc".to_owned()),
        (
            "issuer",
            b.login_as("u", json!({"iss": "https://evil.test"})),
        ),
        ("audience", b.login_as("u", json!({"aud": "messenger"}))),
        ("no audience", b.login_as("u", json!({"aud": null}))),
        ("no expiry", b.login_as("u", json!({"exp": null}))),
        ("expired", b.login_as("u", json!({"exp": now - 60}))),
        ("future", b.login_as("u", json!({"nbf": now + 60}))),
        ("no subject", b.login_as("u", json!({"sub": null}))),
        ("empty subject", b.login_as("u", json!({"sub": ""}))),
    ];
    // Signed by someone else under a published key id.
    let mut header = Header::new(RSA.alg);
    header.kid = Some(RSA.kid.into());
    let claims = b.claims("u");
    tokens.push((
        "signature",
        encode(&header, &claims, &NEXT_RSA.private).unwrap(),
    ));
    // The public key used as an HMAC secret.
    let header = Header {
        kid: Some(RSA.kid.into()),
        ..Default::default()
    };
    let secret = EncodingKey::from_secret(RSA.jwk["n"].as_str().unwrap().as_bytes());
    tokens.push(("hs256", encode(&header, &claims, &secret).unwrap()));
    // {"alg":"none","typ":"JWT"}
    let payload = sign(&RSA, &claims).split('.').nth(1).unwrap().to_owned();
    tokens.push((
        "none",
        format!("eyJhbGciOiJub25lIiwidHlwIjoiSldUIn0.{payload}."),
    ));

    for (what, token) in tokens {
        println!("{what}");
        b.create(&token, json!({}))
            .await
            .fails(401, "login_required");
    }
    let skewed = b.login_as("u", json!({"exp": now - 10, "nbf": now + 10}));
    assert_eq!(b.create(&skewed, json!({})).await.status, 201);
}

#[sqlx::test]
async fn a_bad_login_never_becomes_a_guest(db: PgPool) {
    let b = start(db).await;
    let (_, code) = b.meeting(json!({})).await;
    let expired = format!("Bearer {}", b.login_as("u", json!({"exp": 1})));
    let body = json!({"code": code, "name": "Aziz"}).to_string();
    for value in [expired.as_str(), "Basic YTpi", "Bearer", ""] {
        b.call(
            "POST",
            "/api/meetings/join",
            &[("authorization", value)],
            body.clone(),
        )
        .await
        .fails(401, "login_required");
    }
}

#[sqlx::test]
async fn login_system_outage(db: PgPool) {
    let b = start(db).await;
    b.oidc.lock().unwrap().down = true;
    b.create(&b.login("u"), json!({}))
        .await
        .fails(503, "auth_unavailable");
}

#[sqlx::test]
async fn cached_keys_survive_an_outage_and_rotation_is_noticed(db: PgPool) {
    let b = start(db).await;
    // An unknown key is looked up once, not on every request.
    let next = sign(&NEXT_RSA, &b.claims("u"));
    for _ in 0..5 {
        b.create(&next, json!({}))
            .await
            .fails(401, "login_required");
    }
    assert_eq!(b.oidc.lock().unwrap().fetches, 1);
    b.oidc.lock().unwrap().down = true;
    assert_eq!(b.create(&b.login("u"), json!({})).await.status, 201);

    // The provider starts using the new key.
    {
        let mut oidc = b.oidc.lock().unwrap();
        oidc.down = false;
        oidc.keys = vec![NEXT_RSA.jwk.clone()];
    }
    tokio::time::pause();
    tokio::time::advance(std::time::Duration::from_secs(61)).await;
    tokio::time::resume();
    assert_eq!(b.create(&next, json!({})).await.status, 201);
    b.create(&b.login("u"), json!({}))
        .await
        .fails(401, "login_required");
}

#[sqlx::test]
async fn access_comes_from_the_token(db: PgPool) {
    let b = start(db).await;
    for changes in [
        json!({"access": []}),
        json!({"access": null}),
        json!({"access": ["mail"]}),
        json!({"org_id": null}),
        json!({"org_id": "unknown"}),
    ] {
        b.create(&b.login_as("u", changes), json!({}))
            .await
            .fails(403, "forbidden");
    }
    assert_eq!(b.count("SELECT count(*) FROM users").await, 0);
    let spaced = b.login_as("u", json!({"access": "mail meet"}));
    assert_eq!(b.create(&spaced, json!({})).await.status, 201);
    b.send("POST", "/api/meetings", None, json!({"title": "x"}))
        .await
        .fails(401, "login_required");
}

#[sqlx::test]
async fn single_tenant_needs_no_organization_claim(db: PgPool) {
    let b = start_with(db, "single_tenant = true", "", None).await;
    let login = b.login_as("u", json!({"org_id": null}));
    assert_eq!(b.create(&login, json!({})).await.status, 201);
}

// Meetings and links

#[sqlx::test]
async fn creating_a_meeting(db: PgPool) {
    let b = start(db).await;
    let forged = [
        ("authorization", &*format!("Bearer {}", b.login("u"))),
        ("host", "evil.test"),
    ];
    let answer = b
        .call("POST", "/api/meetings", &forged, r#"{"title":"T"}"#)
        .await;
    assert_eq!(answer.status, 201);
    assert_eq!(answer.headers["cache-control"], "no-store");
    assert!(answer.body["id"].as_str().unwrap().starts_with("mt_"));
    let url = answer.body["url"].as_str().unwrap();
    assert_eq!(url.strip_prefix("https://meet.test/j/").unwrap().len(), 22);

    b.sql("UPDATE tenants SET public_meet_url = 'https://meet.acme.uz/'")
        .await;
    let body = b.create(&b.login("u"), json!({})).await.ok();
    assert!(body["url"]
        .as_str()
        .unwrap()
        .starts_with("https://meet.acme.uz/j/"));
}

#[sqlx::test]
async fn meeting_fields_are_checked(db: PgPool) {
    let b = start(db).await;
    let u = b.login("u");
    for bad in [
        json!({"title": "  "}),
        json!({"title": "ж".repeat(201)}),
        json!({"title": "a\u{0}"}),
        json!({"title": null}),
        json!({"expires_at": unix_now() - 1}),
    ] {
        b.create(&u, bad).await.fails(400, "bad_request");
    }
    let good = json!({"title": "ж".repeat(200), "expires_at": unix_now() + 60});
    assert_eq!(b.create(&u, good).await.status, 201);
}

#[sqlx::test]
async fn rotating_and_revoking(db: PgPool) {
    let b = start(db).await;
    let (id, old) = b.meeting(json!({})).await;
    let (rotate, link) = (
        format!("/api/meetings/{id}/link/rotate"),
        format!("/api/meetings/{id}/link"),
    );
    let owner = b.login("owner");
    let admin = b.login_as("boss", json!({"access": ["meet.admin"]}));
    let stranger = b.login_as("x", json!({"org_id": "other", "access": ["meet.admin"]}));

    for (method, path) in [("POST", &rotate), ("DELETE", &link)] {
        b.send(method, path, None, json!({}))
            .await
            .fails(401, "login_required");
        b.send(method, path, Some(&b.login("colleague")), json!({}))
            .await
            .fails(403, "forbidden");
        b.send(method, path, Some(&stranger), json!({}))
            .await
            .fails(404, "not_found");
    }
    b.send("DELETE", "/api/meetings/mt_1/link", Some(&owner), json!({}))
        .await
        .fails(404, "not_found");

    let code = code_of(&b.send("POST", &rotate, Some(&owner), json!({})).await.ok());
    assert_ne!(code, old);
    b.join(&old, None).await.fails(404, "link_not_found");
    b.join(&code, None).await.ok();

    assert_eq!(
        b.send("DELETE", &link, Some(&admin), json!({}))
            .await
            .status,
        204
    );
    b.join(&code, None).await.fails(410, "link_expired");
    b.join(&code, Some(&owner)).await.fails(410, "link_expired");

    let code = code_of(&b.send("POST", &rotate, Some(&admin), json!({})).await.ok());
    b.join(&code, None).await.ok();
}

// Joining

#[sqlx::test]
async fn a_guest_joins(db: PgPool) {
    let b = start(db).await;
    let (id, code) = b.meeting(json!({"lobby_enabled": true})).await;
    let joined = b.join(&code, None).await.ok();
    assert_eq!(joined["meeting"], json!({"id": id, "title": "Yig‘ilish"}));
    assert_eq!(joined["participant"]["role"], "participant");
    let identity = joined["participant"]["identity"].as_str().unwrap();
    assert!(identity.starts_with("guest:"));
    assert!(joined["rtc"]["url"].as_str().unwrap().ends_with("/v1/rtc"));
    assert_eq!(joined["rejoin_key"].as_str().unwrap().len(), 43);

    let claims = rtc_claims(&joined["rtc"]["token"]);
    assert_eq!(claims["sub"], identity);
    assert_eq!(claims["name"], "Aziz");
    assert_eq!(claims["role"], "participant");
    assert_eq!(claims["exp"], joined["rtc"]["expires_at"]);
    let lifetime = claims["exp"].as_i64().unwrap() - unix_now();
    assert!((895..=900).contains(&lifetime));

    let created = b.rtc.lock().unwrap().created.clone();
    assert_eq!(
        created,
        [json!({"room_id": claims["room"], "lobby_enabled": true, "reopen": false})]
    );
    // The key itself is not stored.
    let key = joined["rejoin_key"].as_str().unwrap();
    let sql = format!("SELECT count(*) FROM session_participants p WHERE p::text LIKE '%{key}%'");
    assert_eq!(b.count(&sql).await, 0);
}

#[sqlx::test]
async fn roles(db: PgPool) {
    let b = start(db).await;
    let (_, code) = b.meeting(json!({})).await;
    let role = |joined: &Value| {
        let claims = rtc_claims(&joined["rtc"]["token"]);
        assert_eq!(claims["role"], joined["participant"]["role"]);
        let kind = claims["sub"]
            .as_str()
            .unwrap()
            .split(':')
            .next()
            .unwrap()
            .to_owned();
        (
            kind,
            claims["role"].as_str().unwrap().to_owned(),
            claims["name"].as_str().unwrap().to_owned(),
        )
    };
    let expect = |kind: &str, role: &str, name: &str| (kind.into(), role.into(), name.into());

    let owner = b.join(&code, Some(&b.login("owner"))).await.ok();
    assert_eq!(role(&owner), expect("user", "host", "Name of owner"));
    let colleague = b.join(&code, Some(&b.login("c"))).await.ok();
    assert_eq!(role(&colleague), expect("user", "participant", "Name of c"));
    let other = b.login_as("o", json!({"org_id": "other"}));
    assert_eq!(
        role(&b.join(&code, Some(&other)).await.ok()),
        expect("guest", "participant", "Name of o")
    );
    let no_access = b.login_as("owner", json!({"access": []}));
    assert_eq!(
        role(&b.join(&code, Some(&no_access)).await.ok()).1,
        "participant"
    );

    let (_, open) = b.meeting(json!({"staff_can_host": true})).await;
    assert_eq!(
        role(&b.join(&open, Some(&b.login("c"))).await.ok()).1,
        "host"
    );
    assert_eq!(
        role(&b.join(&open, Some(&other)).await.ok()).1,
        "participant"
    );
    assert_eq!(role(&b.join(&open, None).await.ok()).1, "participant");
}

#[sqlx::test]
async fn guests_need_permission_of_meeting_and_tenant(db: PgPool) {
    let b = start(db).await;
    let other = b.login_as("o", json!({"org_id": "other"}));
    let (_, closed) = b.meeting(json!({"guests_allowed": false})).await;
    let (_, open) = b.meeting(json!({"guests_allowed": true})).await;
    b.join(&open, None).await.ok();
    b.sql("UPDATE tenants SET guests_allowed = (external_id <> 'acme')")
        .await;
    for code in [closed, open] {
        b.join(&code, None).await.fails(401, "login_required");
        b.join(&code, Some(&other)).await.fails(403, "forbidden");
        b.join(&code, Some(&b.login("c"))).await.ok();
    }
}

#[sqlx::test]
async fn guest_names_are_checked(db: PgPool) {
    let b = start(db).await;
    let (_, code) = b.meeting(json!({})).await;
    for name in [
        json!(null),
        json!(""),
        json!(" "),
        json!("\u{200B}"),
        json!("\u{202E}x"),
        json!("x".repeat(65)),
    ] {
        let body = json!({"code": code, "name": name});
        b.send("POST", "/api/meetings/join", None, body)
            .await
            .fails(400, "name_required");
    }
}

#[sqlx::test]
async fn links_that_do_not_work(db: PgPool) {
    let b = start(db).await;
    for code in [
        "",
        "short",
        "AAAAAAAAAAAAAAAAAAAAAA",
        "AAAAAAAAAAAAAAAAAAAAA\0",
    ] {
        b.join(code, None).await.fails(404, "link_not_found");
    }
    let (_, code) = b.meeting(json!({"expires_at": unix_now() + 60})).await;
    b.join(&code, None).await.ok();
    b.sql(&format!("UPDATE meetings SET expires_at = {}", unix_now()))
        .await;
    b.join(&code, None).await.fails(410, "link_expired");
}

#[sqlx::test]
async fn one_time_meeting_ends_for_good(db: PgPool) {
    let b = start(db).await;
    let (_, code) = b.meeting(json!({})).await;
    // A guest may be the first one.
    let first = b.join(&code, None).await.ok();
    assert_eq!(room(&b.join(&code, None).await.ok()), room(&first));
    // Everybody left for a while: same room again.
    b.rtc.lock().unwrap().rooms.clear();
    assert_eq!(room(&b.join(&code, None).await.ok()), room(&first));

    b.rtc.lock().unwrap().host_ends(&room(&first));
    b.join(&code, None).await.fails(410, "meeting_ended");
    b.join(&code, Some(&b.login("owner")))
        .await
        .fails(410, "meeting_ended");
    // Also after the RTC server forgot about it.
    b.rtc.lock().unwrap().ended.clear();
    b.join(&code, None).await.fails(410, "meeting_ended");
}

#[sqlx::test]
async fn recurring_meeting_is_opened_by_staff(db: PgPool) {
    let b = start(db).await;
    let (_, code) = b.meeting(json!({"recurring": true})).await;
    let other = b.login_as("o", json!({"org_id": "other"}));
    b.join(&code, None).await.fails(409, "not_started");
    b.join(&code, Some(&other)).await.fails(409, "not_started");
    let first = b.join(&code, Some(&b.login("c"))).await.ok();
    assert_eq!(room(&b.join(&code, None).await.ok()), room(&first));

    b.rtc.lock().unwrap().host_ends(&room(&first));
    b.join(&code, None).await.fails(409, "not_started");
    let second = b.join(&code, Some(&b.login("c"))).await.ok();
    assert_ne!(room(&second), room(&first));
    // Staff arriving first after the end gets a new room in one request.
    b.rtc.lock().unwrap().host_ends(&room(&second));
    assert_ne!(
        room(&b.join(&code, Some(&b.login("c"))).await.ok()),
        room(&second)
    );
}

#[sqlx::test]
async fn parallel_joins_share_one_room(db: PgPool) {
    let b = std::sync::Arc::new(start(db).await);
    let (_, code) = b.meeting(json!({})).await;
    let mut tasks = tokio::task::JoinSet::new();
    for _ in 0..20 {
        let (b, code) = (b.clone(), code.clone());
        tasks.spawn(async move { b.join(&code, None).await.ok() });
    }
    let joined = tasks.join_all().await;
    let rooms: std::collections::HashSet<_> = joined.iter().map(room).collect();
    let people: std::collections::HashSet<_> = joined
        .iter()
        .map(|j| j["participant"]["identity"].to_string())
        .collect();
    assert_eq!((rooms.len(), people.len()), (1, 20));
}

#[sqlx::test]
async fn rtc_trouble(db: PgPool) {
    let b = start(db).await;
    let (_, code) = b.meeting(json!({})).await;
    for broken in [
        (500, json!({})),
        (409, json!({"code": "invalid_max_participants"})),
        (400, json!({})),
        (302, json!({})),
        (200, json!({})),
    ] {
        b.rtc.lock().unwrap().broken = Some(broken);
        b.join(&code, None).await.fails(503, "rtc_unavailable");
    }
    b.rtc.lock().unwrap().broken = None;
    b.join(&code, None).await.ok();

    let (_, recurring) = b.meeting(json!({"recurring": true})).await;
    b.rtc.lock().unwrap().all_ended = true;
    b.join(&recurring, Some(&b.login("c")))
        .await
        .fails(503, "rtc_unavailable");
}

// Limits

#[sqlx::test]
async fn limits(db: PgPool) {
    let limits = "[limits]\nper_ip = 6\nunknown_codes_per_ip = 2\nper_code = 8";
    let b = start_with(db, "", limits, None).await;
    let (_, code) = b.meeting(json!({})).await;
    let join = async |code: &str, ip: &str| {
        let body = json!({"code": code, "name": "Aziz"}).to_string();
        b.call(
            "POST",
            "/api/meetings/join",
            &[("x-forwarded-for", ip)],
            body,
        )
        .await
    };
    // Guessing stops early, for that address only.
    for _ in 0..2 {
        join("AAAAAAAAAAAAAAAAAAAAAA", "203.0.113.1")
            .await
            .fails(404, "link_not_found");
    }
    let limited = join(&code, "203.0.113.1").await;
    limited.fails(429, "rate_limited");
    let wait: u64 = limited.headers["retry-after"]
        .to_str()
        .unwrap()
        .parse()
        .unwrap();
    assert!((1..=60).contains(&wait));

    for _ in 0..6 {
        join(&code, "203.0.113.2").await.ok();
    }
    // What the client itself wrote in front does not give a new allowance.
    join(&code, "203.0.113.2").await.fails(429, "rate_limited");
    join(&code, "9.9.9.9, 203.0.113.2")
        .await
        .fails(429, "rate_limited");
    let token = b
        .call(
            "POST",
            "/api/meetings/token",
            &[("x-forwarded-for", "203.0.113.2")],
            r#"{"rejoin_key":"x"}"#,
        )
        .await;
    token.fails(429, "rate_limited");

    join(&code, "203.0.113.3").await.ok();
    join(&code, "203.0.113.4").await.ok();
    join(&code, "203.0.113.5").await.fails(429, "rate_limited");
}

#[sqlx::test]
async fn guests_cannot_use_up_the_link_for_staff(db: PgPool) {
    let b = start_with(db, "", "[limits]\nper_code = 2", None).await;
    let (_, code) = b.meeting(json!({})).await;
    for _ in 0..2 {
        b.join(&code, None).await.ok();
    }
    b.join(&code, None).await.fails(429, "rate_limited");
    let other = b.login_as("o", json!({"org_id": "other"}));
    b.join(&code, Some(&other)).await.fails(429, "rate_limited");
    for _ in 0..3 {
        b.join(&code, Some(&b.login("owner"))).await.ok();
    }
}

// Token refresh

#[sqlx::test]
async fn refresh_keeps_room_and_identity(db: PgPool) {
    let b = start(db).await;
    let (id, code) = b.meeting(json!({})).await;
    let joined = b.join(&code, None).await.ok();
    let owner = b.login("owner");
    let revoke = format!("/api/meetings/{id}/link");
    assert_eq!(
        b.send("DELETE", &revoke, Some(&owner), json!({}))
            .await
            .status,
        204
    );
    // The room was closed because it was empty.
    b.rtc.lock().unwrap().rooms.clear();

    let fresh = b.refresh(&joined, None).await.ok();
    let (old, new) = (
        rtc_claims(&joined["rtc"]["token"]),
        rtc_claims(&fresh["token"]),
    );
    for claim in ["sub", "room", "role", "name"] {
        assert_eq!(old[claim], new[claim]);
    }
    assert_eq!(new["exp"], fresh["expires_at"]);
    assert!(b.rtc.lock().unwrap().rooms.contains(&room(&joined)));

    b.sql("UPDATE meetings SET guests_allowed = false").await;
    b.refresh(&joined, None).await.fails(403, "forbidden");
}

#[sqlx::test]
async fn staff_refresh_needs_their_login(db: PgPool) {
    let b = start(db).await;
    let (_, code) = b.meeting(json!({})).await;
    let owner = b.login("owner");
    let phone = b.join(&code, Some(&owner)).await.ok();
    let laptop = b.join(&code, Some(&owner)).await.ok();
    assert_eq!(phone["participant"], laptop["participant"]);
    for device in [&phone, &laptop] {
        let fresh = b.refresh(device, Some(&owner)).await.ok();
        assert_eq!(rtc_claims(&fresh["token"])["role"], "host");
    }
    b.refresh(&phone, None).await.fails(401, "login_required");
    b.refresh(&phone, Some(&b.login("c")))
        .await
        .fails(403, "forbidden");
    for changes in [json!({"access": []}), json!({"org_id": "other"})] {
        let changed = b.login_as("owner", changes);
        b.refresh(&phone, Some(&changed))
            .await
            .fails(403, "forbidden");
    }
}

#[sqlx::test]
async fn refresh_after_the_end(db: PgPool) {
    let b = start(db).await;
    let (_, code) = b.meeting(json!({})).await;
    b.refresh(&json!({"rejoin_key": "unknown"}), None)
        .await
        .fails(410, "meeting_ended");
    let joined = b.join(&code, None).await.ok();
    b.rtc.lock().unwrap().host_ends(&room(&joined));
    b.refresh(&joined, None).await.fails(410, "meeting_ended");
    // Remembered here, whatever the RTC server says later.
    b.rtc.lock().unwrap().ended.clear();
    b.refresh(&joined, None).await.fails(410, "meeting_ended");
    b.join(&code, None).await.fails(410, "meeting_ended");
}

// Housekeeping

#[sqlx::test]
async fn sweeper_settles_idle_sessions(db: PgPool) {
    let b = start(db).await;
    let mut codes = Vec::new();
    let mut rooms = Vec::new();
    for _ in 0..4 {
        let (_, code) = b.meeting(json!({})).await;
        rooms.push(room(&b.join(&code, None).await.ok()));
        codes.push(code);
    }
    // 0: abandoned, 1: ended by the host, 2: still running, 3: left recently.
    b.sql(&format!(
        "UPDATE meeting_sessions SET active_at = {}",
        unix_now() - IDLE_SECS
    ))
    .await;
    b.sql(&format!(
        "UPDATE meeting_sessions SET active_at = active_at + 60 WHERE room_id = '{}'",
        rooms[3]
    ))
    .await;
    {
        let mut rtc = b.rtc.lock().unwrap();
        rtc.host_ends(&rooms[1]);
        rtc.rooms.remove(&rooms[0]);
        rtc.rooms.remove(&rooms[3]);
    }
    // No answer from the RTC server: nothing is decided.
    b.rtc.lock().unwrap().broken = Some((500, json!({})));
    sweep(&b.app).await;
    assert_eq!(
        b.count("SELECT count(*) FROM meeting_sessions WHERE ended_at IS NULL")
            .await,
        4
    );

    b.rtc.lock().unwrap().broken = None;
    sweep(&b.app).await;
    let reason = async |room: &str| -> Option<String> {
        sqlx::query_scalar("SELECT end_reason FROM meeting_sessions WHERE room_id = $1")
            .bind(room)
            .fetch_one(&b.app.db)
            .await
            .unwrap()
    };
    assert_eq!(reason(&rooms[0]).await.as_deref(), Some("stale"));
    assert_eq!(reason(&rooms[1]).await.as_deref(), Some("ended"));
    assert_eq!(reason(&rooms[2]).await, None);
    assert_eq!(reason(&rooms[3]).await, None);
    assert!(
        !b.rtc.lock().unwrap().rooms.contains(&rooms[0]),
        "the probe room is removed"
    );

    b.rtc.lock().unwrap().ended.clear();
    assert_ne!(
        room(&b.join(&codes[0], None).await.ok()),
        rooms[0],
        "an abandoned meeting reopens"
    );
    b.join(&codes[1], None).await.fails(410, "meeting_ended");
    assert_eq!(room(&b.join(&codes[2], None).await.ok()), rooms[2]);
}

#[sqlx::test]
async fn sweeper_leaves_a_session_somebody_just_joined(db: PgPool) {
    use ecochain_meet_backend::store::{close_session, EndReason};
    let b = start(db).await;
    let (_, code) = b.meeting(json!({})).await;
    let first = b.join(&code, None).await.ok();
    let idle_since = unix_now() - IDLE_SECS;
    b.sql(&format!(
        "UPDATE meeting_sessions SET active_at = {idle_since}"
    ))
    .await;
    let id = room(&first).split(':').nth(1).unwrap().parse().unwrap();
    // The sweeper read `idle_since`, then somebody joins, then it closes.
    b.join(&code, None).await.ok();
    assert!(
        !close_session(&b.app.db, id, EndReason::Stale, Some(idle_since))
            .await
            .unwrap()
    );
    b.refresh(&first, None).await.ok();
}

#[sqlx::test]
async fn old_participants_are_deleted(db: PgPool) {
    let b = start(db).await;
    for days in [29, 31] {
        let (_, code) = b.meeting(json!({})).await;
        b.join(&code, None).await.ok();
        let ended = unix_now() - days * 24 * 3600;
        b.sql(&format!("UPDATE meeting_sessions SET ended_at = {ended}, end_reason = 'ended' WHERE ended_at IS NULL")).await;
    }
    sweep(&b.app).await;
    assert_eq!(
        b.count("SELECT count(*) FROM session_participants").await,
        1
    );
}
