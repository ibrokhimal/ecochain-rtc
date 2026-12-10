//! Creating meetings, rotating and revoking their links.

use crate::{
    auth::Principal,
    error::ApiError,
    store::{self, Meeting, Staff},
    unix_now, App,
};
use base64::{engine::general_purpose::URL_SAFE_NO_PAD, Engine};
use rand::{rngs::OsRng, RngCore};
use serde::Deserialize;
use uuid::Uuid;

#[derive(Debug, Deserialize)]
pub struct NewMeeting {
    title: String,
    #[serde(default)]
    recurring: bool,
    /// Unix seconds.
    #[serde(default)]
    expires_at: Option<i64>,
    #[serde(default = "yes")]
    guests_allowed: bool,
    #[serde(default = "yes")]
    lobby_enabled: bool,
    #[serde(default)]
    staff_can_host: bool,
}

fn yes() -> bool {
    true
}

/// Public form of a meeting id.
pub fn public_id(id: Uuid) -> String {
    format!("mt_{}", id.simple())
}

fn parse_id(text: &str) -> Result<Uuid, ApiError> {
    text.strip_prefix("mt_")
        .and_then(|id| Uuid::try_parse(id).ok())
        .ok_or(ApiError::NotFound)
}

/// `N` random bytes as base64url.
pub fn random_text<const N: usize>() -> String {
    let mut bytes = [0u8; N];
    OsRng.fill_bytes(&mut bytes);
    URL_SAFE_NO_PAD.encode(bytes)
}

fn new_code() -> String {
    random_text::<16>()
}

/// The base comes from configuration, never from the request: a forged `Host`
/// header must not produce a link to another domain.
fn link(app: &App, tenant_url: Option<&str>, code: &str) -> String {
    let base = tenant_url.unwrap_or(app.config.public_meet_url.as_str());
    format!("{}/j/{code}", base.trim_end_matches('/'))
}

async fn require_staff(app: &App, who: Option<Principal>) -> Result<Staff, ApiError> {
    let who = who.ok_or(ApiError::LoginRequired)?;
    store::staff(app, &who).await?.ok_or(ApiError::Forbidden)
}

/// Returns the meeting id and its link.
pub async fn create(
    app: &App,
    who: Option<Principal>,
    new: NewMeeting,
) -> Result<(String, String), ApiError> {
    let staff = require_staff(app, who).await?;
    let title = new.title.trim();
    if !(1..=200).contains(&title.chars().count()) || title.chars().any(char::is_control) {
        return Err(ApiError::BadRequest("title must be 1 to 200 characters"));
    }
    let now = unix_now();
    if new.expires_at.is_some_and(|at| at <= now) {
        return Err(ApiError::BadRequest("expires_at is in the past"));
    }
    let id = Uuid::new_v4();
    let code = new_code();
    let tenant_url: Option<String> = sqlx::query_scalar(
        "WITH added AS (
             INSERT INTO meetings (id, tenant_id, owner_id, title, code, expires_at, recurring,
                                   guests_allowed, lobby_enabled, staff_can_host, created_at)
             VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11))
         SELECT public_meet_url FROM tenants WHERE id = $2",
    )
    .bind(id)
    .bind(staff.tenant_id)
    .bind(staff.user_id)
    .bind(title)
    .bind(&code)
    .bind(new.expires_at)
    .bind(new.recurring)
    .bind(new.guests_allowed)
    .bind(new.lobby_enabled)
    .bind(new.staff_can_host)
    .bind(now)
    .fetch_one(&app.db)
    .await?;
    Ok((public_id(id), link(app, tenant_url.as_deref(), &code)))
}

/// Replaces the link; the old one stops working. People inside stay.
pub async fn rotate(app: &App, who: Option<Principal>, id: &str) -> Result<String, ApiError> {
    let meeting = managed(app, who, id).await?;
    let code = new_code();
    sqlx::query("UPDATE meetings SET code = $2, code_revoked_at = NULL WHERE id = $1")
        .bind(meeting.id)
        .bind(&code)
        .execute(&app.db)
        .await?;
    Ok(link(app, meeting.public_meet_url.as_deref(), &code))
}

pub async fn revoke(app: &App, who: Option<Principal>, id: &str) -> Result<(), ApiError> {
    let meeting = managed(app, who, id).await?;
    sqlx::query(
        "UPDATE meetings SET code_revoked_at = COALESCE(code_revoked_at, $2) WHERE id = $1",
    )
    .bind(meeting.id)
    .bind(unix_now())
    .execute(&app.db)
    .await?;
    Ok(())
}

/// The meeting, if the caller owns it or administers its tenant.
async fn managed(app: &App, who: Option<Principal>, id: &str) -> Result<Meeting, ApiError> {
    let staff = require_staff(app, who).await?;
    let meeting = store::meeting_by_id(&app.db, parse_id(id)?)
        .await?
        // Other tenants must not learn that the id exists.
        .filter(|m| m.tenant_id == staff.tenant_id)
        .ok_or(ApiError::NotFound)?;
    if meeting.owner_id != staff.user_id && !staff.admin {
        return Err(ApiError::Forbidden);
    }
    Ok(meeting)
}
