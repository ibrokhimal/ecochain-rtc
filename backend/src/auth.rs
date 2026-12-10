//! Employees are recognised by access tokens of an external login system
//! (OpenID Connect). This backend has no passwords; it only checks signatures.

use crate::{config::OidcConfig, error::ApiError};
use axum::http::{header::AUTHORIZATION, HeaderMap};
use jsonwebtoken::{
    decode, decode_header,
    jwk::{JwkSet, PublicKeyUse},
    Algorithm, DecodingKey, Validation,
};
use serde::Deserialize;
use serde_json::{Map, Value};
use std::time::Duration;
use tokio::{
    sync::{Mutex, RwLock},
    time::Instant,
};

/// How often keys may be fetched because of an unknown `kid`.
const REFRESH_INTERVAL: Duration = Duration::from_secs(60);
/// How often to try while there are no keys at all.
const RETRY_INTERVAL: Duration = Duration::from_secs(2);
const MAX_TOKEN_LEN: usize = 16 * 1024;

/// Whoever signed in, as described by the token.
#[derive(Debug, Clone)]
pub struct Principal {
    pub issuer: String,
    pub subject: String,
    pub name: Option<String>,
    /// Organization claim.
    pub org: Option<String>,
    /// May use Meet.
    pub meet: bool,
    /// Meet administrator of the organization.
    pub admin: bool,
}

pub struct Oidc {
    config: OidcConfig,
    http: reqwest::Client,
    keys: RwLock<Option<JwkSet>>,
    /// Last fetch attempt; also makes fetches exclusive.
    fetched: Mutex<Option<Instant>>,
}

#[derive(Deserialize)]
struct Discovery {
    issuer: String,
    jwks_uri: String,
}

impl Oidc {
    pub fn new(config: OidcConfig, http: reqwest::Client) -> Self {
        Self {
            config,
            http,
            keys: RwLock::default(),
            fetched: Mutex::default(),
        }
    }

    /// `None` without an `Authorization` header. A header that is present but
    /// not valid is an error: its sender must not silently become a guest.
    pub async fn principal(&self, headers: &HeaderMap) -> Result<Option<Principal>, ApiError> {
        let Some(value) = headers.get(AUTHORIZATION) else {
            return Ok(None);
        };
        let token = value
            .to_str()
            .ok()
            .and_then(|v| v.split_once(' '))
            .filter(|(scheme, _)| scheme.eq_ignore_ascii_case("bearer"))
            .map(|(_, token)| token.trim())
            .ok_or(ApiError::LoginRequired)?;
        self.verify(token).await.map(Some)
    }

    async fn verify(&self, token: &str) -> Result<Principal, ApiError> {
        if token.len() > MAX_TOKEN_LEN {
            return Err(ApiError::LoginRequired);
        }
        let header = decode_header(token).map_err(|_| ApiError::LoginRequired)?;
        // Asymmetric only: a public key must never be usable as an HMAC secret.
        if !matches!(header.alg, Algorithm::RS256 | Algorithm::ES256) {
            return Err(ApiError::LoginRequired);
        }
        let key = self.key(header.kid.as_deref()).await?;

        let mut validation = Validation::new(header.alg);
        validation.leeway = 30;
        validation.validate_nbf = true;
        validation.set_issuer(&[&self.config.issuer]);
        validation.set_audience(&[&self.config.audience]);
        validation.set_required_spec_claims(&["exp", "iss", "aud", "sub"]);
        let claims = decode::<Map<String, Value>>(token, &key, &validation)
            .map_err(|error| {
                tracing::debug!(%error, "access token refused");
                ApiError::LoginRequired
            })?
            .claims;

        let text = |name: &str| {
            claims
                .get(name)
                .and_then(Value::as_str)
                .filter(|v| !v.is_empty())
                .map(str::to_owned)
        };
        let access = access_list(claims.get(&self.config.access_claim));
        let admin = access.contains(&"meet.admin");
        Ok(Principal {
            issuer: self.config.issuer.clone(),
            subject: text("sub").ok_or(ApiError::LoginRequired)?,
            name: text("name"),
            org: text(&self.config.org_claim),
            meet: admin || access.contains(&"meet"),
            admin,
        })
    }

    async fn key(&self, kid: Option<&str>) -> Result<DecodingKey, ApiError> {
        if let Some(key) = find_key(self.keys.read().await.as_ref(), kid) {
            return Ok(key);
        }
        let mut fetched = self.fetched.lock().await;
        // Another request may have fetched them while this one waited.
        let have_keys = {
            let keys = self.keys.read().await;
            if let Some(key) = find_key(keys.as_ref(), kid) {
                return Ok(key);
            }
            keys.is_some()
        };
        let interval = if have_keys {
            REFRESH_INTERVAL
        } else {
            RETRY_INTERVAL
        };
        if fetched.is_none_or(|at| at.elapsed() >= interval) {
            *fetched = Some(Instant::now());
            match self.fetch().await {
                Ok(keys) => *self.keys.write().await = Some(keys),
                Err(error) => tracing::warn!(%error, "cannot fetch keys of the login system"),
            }
        }
        let keys = self.keys.read().await;
        match (find_key(keys.as_ref(), kid), keys.is_some()) {
            (Some(key), _) => Ok(key),
            (None, true) => Err(ApiError::LoginRequired),
            (None, false) => Err(ApiError::AuthUnavailable),
        }
    }

    async fn fetch(&self) -> anyhow::Result<JwkSet> {
        let url = format!(
            "{}/.well-known/openid-configuration",
            self.config.issuer.trim_end_matches('/')
        );
        let discovery: Discovery = self.get(&url).await?;
        anyhow::ensure!(discovery.issuer == self.config.issuer, "issuer mismatch");
        anyhow::ensure!(
            discovery.jwks_uri.starts_with("https://") || self.config.issuer.starts_with("http://"),
            "jwks_uri is not https"
        );
        // Unknown key types must not make the known ones unusable.
        let raw: Value = self.get(&discovery.jwks_uri).await?;
        let keys = raw["keys"]
            .as_array()
            .ok_or_else(|| anyhow::anyhow!("no keys"))?
            .iter()
            .filter_map(|key| serde_json::from_value(key.clone()).ok())
            .collect();
        Ok(JwkSet { keys })
    }

    async fn get<T: serde::de::DeserializeOwned>(&self, url: &str) -> anyhow::Result<T> {
        let response = self.http.get(url).send().await?;
        anyhow::ensure!(response.status().is_success(), "HTTP {}", response.status());
        Ok(response.json().await?)
    }
}

/// Without a `kid` the key is clear only when there is exactly one.
fn find_key(keys: Option<&JwkSet>, kid: Option<&str>) -> Option<DecodingKey> {
    let mut signing = keys?.keys.iter().filter(|k| {
        !matches!(
            k.common.public_key_use,
            Some(PublicKeyUse::Encryption | PublicKeyUse::Other(_))
        )
    });
    let jwk = match kid {
        Some(kid) => signing.find(|k| k.common.key_id.as_deref() == Some(kid))?,
        None => signing.next().filter(|_| signing.next().is_none())?,
    };
    DecodingKey::from_jwk(jwk).ok()
}

/// A list of strings, or one string separated by spaces like `scope`.
fn access_list(claim: Option<&Value>) -> Vec<&str> {
    match claim {
        Some(Value::Array(items)) => items.iter().filter_map(Value::as_str).collect(),
        Some(Value::String(text)) => text.split_whitespace().collect(),
        _ => Vec::new(),
    }
}
