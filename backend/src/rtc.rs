//! The RTC server: opening rooms through its admin API and signing tokens
//! (`docs/PROTOCOL.md` §4).

use crate::{config::RtcServerConfig, error::ApiError};
use jsonwebtoken::{encode, EncodingKey, Header};
use serde::Deserialize;
use serde_json::{json, Value};
use std::collections::HashSet;

/// Waiting in the lobby ends when the token expires, so not shorter.
pub const TOKEN_TTL_SECS: i64 = 15 * 60;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum RoomState {
    /// The room was not running; it is now.
    Created,
    Running,
    /// The host ended it.
    Ended,
}

pub struct RtcServer {
    config: RtcServerConfig,
    http: reqwest::Client,
}

impl RtcServer {
    pub fn new(config: RtcServerConfig, http: reqwest::Client) -> Self {
        Self { config, http }
    }

    pub fn id(&self) -> &str {
        &self.config.id
    }

    pub fn public_url(&self) -> &str {
        self.config.public_url.as_str()
    }

    /// Opens the room unless it is running. Never reopens an ended one.
    pub async fn ensure_room(&self, room_id: &str, lobby: bool) -> Result<RoomState, ApiError> {
        let request = self
            .http
            .post(self.admin_url("v1/rooms"))
            .json(&json!({"room_id": room_id, "lobby_enabled": lobby, "reopen": false}));
        let (status, body) = self.send(request).await?;
        match (status, body["code"].as_str()) {
            (201, _) => Ok(RoomState::Created),
            (409, Some("room_exists")) => Ok(RoomState::Running),
            (409, Some("room_ended")) => Ok(RoomState::Ended),
            (_, code) => Err(self.unexpected(status, code)),
        }
    }

    pub async fn running_rooms(&self) -> Result<HashSet<String>, ApiError> {
        #[derive(Deserialize)]
        struct Rooms {
            rooms: Vec<Room>,
        }
        #[derive(Deserialize)]
        struct Room {
            room_id: String,
        }
        let (status, body) = self.send(self.http.get(self.admin_url("v1/rooms"))).await?;
        match serde_json::from_value::<Rooms>(body) {
            Ok(list) if status == 200 => Ok(list.rooms.into_iter().map(|r| r.room_id).collect()),
            _ => Err(self.unexpected(status, None)),
        }
    }

    pub async fn end_room(&self, room_id: &str) -> Result<(), ApiError> {
        let request = self
            .http
            .delete(self.admin_url(&format!("v1/rooms/{room_id}")));
        match self.send(request).await? {
            (200..=299 | 404, _) => Ok(()),
            (status, body) => Err(self.unexpected(status, body["code"].as_str())),
        }
    }

    /// Signs a room token; returns it with its expiry.
    pub fn token(
        &self,
        room_id: &str,
        identity: &str,
        name: &str,
        role: &str,
        now: i64,
    ) -> (String, i64) {
        let exp = now + TOKEN_TTL_SECS;
        let claims = json!({
            "iss": self.config.issuer, "sub": identity, "room": room_id,
            "name": name, "role": role, "iat": now, "exp": exp,
        });
        let key = EncodingKey::from_secret(self.config.token_secret.expose().as_bytes());
        // HS256 over JSON cannot fail.
        let token = encode(&Header::default(), &claims, &key).expect("HS256 token");
        (token, exp)
    }

    fn admin_url(&self, path: &str) -> String {
        format!(
            "{}/{path}",
            self.config.admin_url.as_str().trim_end_matches('/')
        )
    }

    async fn send(&self, request: reqwest::RequestBuilder) -> Result<(u16, Value), ApiError> {
        let response = request
            .bearer_auth(self.config.admin_key.expose())
            .send()
            .await
            .map_err(|error| {
                tracing::warn!(rtc_server = self.id(), error = %error.without_url(), "RTC server unreachable");
                ApiError::RtcUnavailable
            })?;
        let status = response.status().as_u16();
        Ok((status, response.json().await.unwrap_or(Value::Null)))
    }

    fn unexpected(&self, status: u16, code: Option<&str>) -> ApiError {
        tracing::error!(
            rtc_server = self.id(),
            status,
            code,
            "unexpected answer of the RTC server"
        );
        ApiError::RtcUnavailable
    }
}
