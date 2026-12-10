//! Joining by link and refreshing RTC tokens.

use crate::{
    auth::Principal,
    error::ApiError,
    limit::Key,
    meetings::{public_id, random_text},
    rtc::RoomState,
    store::{self, EndReason, Meeting, Session},
    unix_now, App,
};
use axum::http::HeaderMap;
use serde::Deserialize;
use serde_json::{json, Value};
use sha2::{Digest, Sha256};
use std::net::IpAddr;
use uuid::Uuid;

#[derive(Deserialize)]
pub struct JoinRequest {
    code: String,
    #[serde(default)]
    name: Option<String>,
}

#[derive(Deserialize)]
pub struct TokenRequest {
    rejoin_key: String,
}

struct Joiner {
    identity: String,
    user_id: Option<Uuid>,
    name: String,
    role: &'static str,
}

pub async fn join(
    app: &App,
    ip: IpAddr,
    headers: &HeaderMap,
    request: JoinRequest,
) -> Result<Value, ApiError> {
    let limits = &app.config.limits;
    let unknown = Key::UnknownCode(ip);
    app.limits
        .check(unknown.clone(), limits.unknown_codes_per_ip)?;
    let meeting = match is_code(&request.code) {
        true => store::meeting_by_code(&app.db, &request.code).await?,
        false => None,
    };
    let Some(meeting) = meeting else {
        app.limits.hit(unknown, limits.unknown_codes_per_ip)?;
        return Err(ApiError::LinkNotFound);
    };
    if meeting.code_revoked_at.is_some() || meeting.expires_at.is_some_and(|at| at <= unix_now()) {
        return Err(ApiError::LinkExpired);
    }

    let who = app.oidc.principal(headers).await?;
    let joiner = joiner(app, &meeting, who, request.name.as_deref()).await?;
    if joiner.user_id.is_none() {
        // Guests only: whoever has the link could otherwise lock out the host.
        app.limits.hit(Key::Code(request.code), limits.per_code)?;
    }
    let session = running_session(app, &meeting, joiner.user_id.is_some()).await?;

    let now = unix_now();
    let rejoin_key = random_text::<32>();
    sqlx::query(
        "INSERT INTO session_participants
             (rejoin_key_hash, session_id, identity, user_id, name, role, joined_at)
         VALUES ($1, $2, $3, $4, $5, $6, $7)",
    )
    .bind(hash(&rejoin_key))
    .bind(session.id)
    .bind(&joiner.identity)
    .bind(joiner.user_id)
    .bind(&joiner.name)
    .bind(joiner.role)
    .bind(now)
    .execute(&app.db)
    .await?;

    let rtc = app.rtc(&session.rtc_server_id)?;
    let (token, expires_at) = rtc.token(
        &session.room_id,
        &joiner.identity,
        &joiner.name,
        joiner.role,
        now,
    );
    Ok(json!({
        "meeting": {"id": public_id(meeting.id), "title": meeting.title},
        "participant": {"identity": joiner.identity, "role": joiner.role},
        "rtc": {"url": rtc.public_url(), "token": token, "expires_at": expires_at},
        "rejoin_key": rejoin_key,
    }))
}

/// Decides who is joining: an employee of the meeting's tenant, or a guest.
async fn joiner(
    app: &App,
    meeting: &Meeting,
    who: Option<Principal>,
    name: Option<&str>,
) -> Result<Joiner, ApiError> {
    if let Some(who) = &who {
        let staff = store::staff(app, who).await?;
        if let Some(staff) = staff.filter(|s| s.tenant_id == meeting.tenant_id) {
            let host = staff.user_id == meeting.owner_id || meeting.staff_can_host;
            return Ok(Joiner {
                identity: format!("user:{}", staff.user_id),
                user_id: Some(staff.user_id),
                name: staff.name,
                role: if host { "host" } else { "participant" },
            });
        }
    }
    if !meeting.guests_allowed {
        return Err(match who {
            Some(_) => ApiError::Forbidden,
            None => ApiError::LoginRequired,
        });
    }
    let name = name
        .and_then(clean_name)
        .or_else(|| who.as_ref()?.name.as_deref().and_then(clean_name))
        .ok_or(ApiError::NameRequired)?;
    Ok(Joiner {
        identity: format!("guest:{}", Uuid::new_v4()),
        user_id: None,
        name,
        role: "participant",
    })
}

/// A session whose RTC room is running.
async fn running_session(
    app: &App,
    meeting: &Meeting,
    is_staff: bool,
) -> Result<Session, ApiError> {
    for _ in 0..3 {
        let session = store::open_session(&app.db, meeting, is_staff, app.rtc[0].id()).await?;
        let rtc = app.rtc(&session.rtc_server_id)?;
        match rtc
            .ensure_room(&session.room_id, meeting.lobby_enabled)
            .await?
        {
            RoomState::Created | RoomState::Running => return Ok(session),
            // The next round opens a new session or refuses, by the rules of
            // `open_session`.
            RoomState::Ended => {
                store::close_session(&app.db, session.id, EndReason::Ended, None).await?;
            }
        }
    }
    tracing::error!("every new RTC room is reported as ended");
    Err(ApiError::RtcUnavailable)
}

/// A fresh RTC token for the same room and identity.
pub async fn refresh(
    app: &App,
    headers: &HeaderMap,
    request: TokenRequest,
) -> Result<Value, ApiError> {
    let found = store::rejoin(&app.db, &hash(&request.rejoin_key))
        .await?
        .filter(|r| r.ended_at.is_none())
        .ok_or(ApiError::MeetingEnded)?;

    match found.user_id {
        // The key alone would let a dismissed employee stay forever.
        Some(user_id) => {
            let who = app.oidc.principal(headers).await?;
            let who = who.ok_or(ApiError::LoginRequired)?;
            store::staff(app, &who)
                .await?
                .filter(|s| s.user_id == user_id && s.tenant_id == found.tenant_id)
                .ok_or(ApiError::Forbidden)?;
        }
        None if !found.guests_allowed => return Err(ApiError::Forbidden),
        None => {}
    }

    if !store::touch_session(&app.db, found.session_id).await? {
        return Err(ApiError::MeetingEnded);
    }
    let rtc = app.rtc(&found.rtc_server_id)?;
    if rtc.ensure_room(&found.room_id, found.lobby_enabled).await? == RoomState::Ended {
        store::close_session(&app.db, found.session_id, EndReason::Ended, None).await?;
        return Err(ApiError::MeetingEnded);
    }
    let (token, expires_at) = rtc.token(
        &found.room_id,
        &found.identity,
        &found.name,
        &found.role,
        unix_now(),
    );
    Ok(json!({"token": token, "expires_at": expires_at}))
}

fn hash(rejoin_key: &str) -> Vec<u8> {
    Sha256::digest(rejoin_key.as_bytes()).to_vec()
}

fn is_code(text: &str) -> bool {
    text.len() == 22
        && text
            .bytes()
            .all(|b| b.is_ascii_alphanumeric() || matches!(b, b'-' | b'_'))
}

const MAX_NAME_CHARS: usize = 64;

/// Control characters, line separators and marks that reorder text around them.
fn is_forbidden(c: char) -> bool {
    c.is_control()
        || matches!(c, '\u{061C}' | '\u{200E}' | '\u{200F}' | '\u{2028}'..='\u{202E}' | '\u{2066}'..='\u{2069}')
}

/// Characters that leave nothing on the screen by themselves.
fn is_blank(c: char) -> bool {
    c.is_whitespace()
        || matches!(c, '\u{00AD}' | '\u{034F}' | '\u{115F}' | '\u{1160}' | '\u{17B4}' | '\u{17B5}'
            | '\u{180B}'..='\u{180E}' | '\u{200B}'..='\u{200D}' | '\u{2060}'..='\u{2064}'
            | '\u{2800}' | '\u{3164}' | '\u{FE00}'..='\u{FE0F}' | '\u{FEFF}' | '\u{FFA0}'
            | '\u{E0000}'..='\u{E0FFF}')
}

/// A name typed by a guest, or `None` when it cannot be shown.
fn clean_name(name: &str) -> Option<String> {
    let name = name.trim();
    let valid = name.chars().count() <= MAX_NAME_CHARS
        && !name.chars().any(is_forbidden)
        && !name.chars().all(is_blank);
    valid.then(|| name.to_owned())
}

/// An employee's name from the login system, made presentable: they cannot
/// correct it in the app, so it is never a reason to refuse them.
pub fn display_name(name: Option<&str>) -> String {
    let name: String = name
        .unwrap_or_default()
        .trim()
        .chars()
        .filter(|c| !is_forbidden(*c))
        .take(MAX_NAME_CHARS)
        .collect();
    clean_name(&name).unwrap_or_else(|| "Xodim".into())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn names() {
        assert_eq!(clean_name("  Aziz  ").as_deref(), Some("Aziz"));
        assert_eq!(
            clean_name("O‘tkir Ғани 👩‍💻").as_deref(),
            Some("O‘tkir Ғани 👩‍💻")
        );
        assert!(clean_name(&"ж".repeat(64)).is_some());
        for bad in [
            "",
            "   ",
            "\u{200B}\u{2060}",
            "\u{3164}",
            "a\nb",
            "a\0b",
            "\u{202E}nimdA",
        ] {
            assert_eq!(clean_name(bad), None, "{bad:?}");
        }
        assert_eq!(clean_name(&"ж".repeat(65)), None);
        assert_eq!(display_name(Some(&"ж".repeat(90))), "ж".repeat(64));
        assert_eq!(display_name(Some("A\u{202E}li")), "Ali");
        assert_eq!(display_name(None), "Xodim");
    }
}
