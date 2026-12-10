//! SQL. No function here talks to another server, so no transaction ever
//! waits for the network.

use crate::{auth::Principal, error::ApiError, join::display_name, unix_now, App};
use sqlx::{FromRow, PgPool};
use uuid::Uuid;

pub static MIGRATOR: sqlx::migrate::Migrator = sqlx::migrate!();

/// An employee who may use Meet in a known tenant.
#[derive(Debug, Clone)]
pub struct Staff {
    pub user_id: Uuid,
    pub tenant_id: Uuid,
    pub name: String,
    pub admin: bool,
}

#[derive(Debug, Clone, FromRow)]
pub struct Meeting {
    pub id: Uuid,
    pub tenant_id: Uuid,
    pub owner_id: Uuid,
    pub title: String,
    pub code_revoked_at: Option<i64>,
    pub expires_at: Option<i64>,
    pub recurring: bool,
    /// Both the tenant and the meeting allow guests.
    pub guests_allowed: bool,
    pub lobby_enabled: bool,
    pub staff_can_host: bool,
    /// Link base of the tenant.
    pub public_meet_url: Option<String>,
}

const MEETING: &str = "SELECT m.id, m.tenant_id, m.owner_id, m.title, m.code_revoked_at,
    m.expires_at, m.recurring, m.guests_allowed AND t.guests_allowed AS guests_allowed,
    m.lobby_enabled, m.staff_can_host, t.public_meet_url
    FROM meetings m JOIN tenants t ON t.id = m.tenant_id";

#[derive(Debug, Clone, FromRow)]
pub struct Session {
    pub id: Uuid,
    pub room_id: String,
    pub rtc_server_id: String,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum EndReason {
    /// The host ended the meeting.
    Ended,
    /// Everybody left without ending it.
    Stale,
}

/// Finds the employee and remembers them. `None`: no access to Meet, or an
/// organization this installation does not know.
pub async fn staff(app: &App, who: &Principal) -> Result<Option<Staff>, ApiError> {
    if !who.meet {
        return Ok(None);
    }
    let tenant: Option<Uuid> = if app.config.single_tenant {
        let tenants: Vec<Uuid> = sqlx::query_scalar("SELECT id FROM tenants LIMIT 2")
            .fetch_all(&app.db)
            .await?;
        if tenants.len() != 1 {
            tracing::error!("single_tenant needs exactly one tenant, see `tenant add`");
            return Err(ApiError::Internal);
        }
        tenants.first().copied()
    } else if let Some(org) = &who.org {
        sqlx::query_scalar("SELECT id FROM tenants WHERE external_id = $1")
            .bind(org)
            .fetch_optional(&app.db)
            .await?
    } else {
        None
    };
    let Some(tenant_id) = tenant else {
        return Ok(None);
    };
    let name = display_name(who.name.as_deref());
    let user_id = sqlx::query_scalar(
        "INSERT INTO users (id, tenant_id, issuer, subject, name) VALUES ($1, $2, $3, $4, $5)
         ON CONFLICT (issuer, subject)
         DO UPDATE SET tenant_id = excluded.tenant_id, name = excluded.name
         RETURNING id",
    )
    .bind(Uuid::new_v4())
    .bind(tenant_id)
    .bind(&who.issuer)
    .bind(&who.subject)
    .bind(&name)
    .fetch_one(&app.db)
    .await?;
    Ok(Some(Staff {
        user_id,
        tenant_id,
        name,
        admin: who.admin,
    }))
}

pub async fn meeting_by_code(db: &PgPool, code: &str) -> Result<Option<Meeting>, ApiError> {
    Ok(sqlx::query_as(&format!("{MEETING} WHERE m.code = $1"))
        .bind(code)
        .fetch_optional(db)
        .await?)
}

pub async fn meeting_by_id(db: &PgPool, id: Uuid) -> Result<Option<Meeting>, ApiError> {
    Ok(sqlx::query_as(&format!("{MEETING} WHERE m.id = $1"))
        .bind(id)
        .fetch_optional(db)
        .await?)
}

/// The open session of the meeting, or a new one where the rules allow it.
pub async fn open_session(
    db: &PgPool,
    meeting: &Meeting,
    is_staff: bool,
    rtc_server_id: &str,
) -> Result<Session, ApiError> {
    let now = unix_now();
    let mut tx = db.begin().await?;
    // People joining at the same moment queue here and share one session.
    sqlx::query("SELECT 1 FROM meetings WHERE id = $1 FOR UPDATE")
        .bind(meeting.id)
        .execute(&mut *tx)
        .await?;
    // Touching it keeps the sweeper away until the RTC room is running.
    let open: Option<Session> = sqlx::query_as(
        "UPDATE meeting_sessions SET active_at = GREATEST(active_at, $2)
         WHERE meeting_id = $1 AND ended_at IS NULL
         RETURNING id, room_id, rtc_server_id",
    )
    .bind(meeting.id)
    .bind(now)
    .fetch_optional(&mut *tx)
    .await?;
    if let Some(session) = open {
        tx.commit().await?;
        return Ok(session);
    }

    if meeting.recurring {
        if !is_staff {
            return Err(ApiError::NotStarted);
        }
    } else {
        let over: bool = sqlx::query_scalar(
            "SELECT EXISTS (SELECT 1 FROM meeting_sessions
             WHERE meeting_id = $1 AND end_reason = 'ended')",
        )
        .bind(meeting.id)
        .fetch_one(&mut *tx)
        .await?;
        if over {
            return Err(ApiError::MeetingEnded);
        }
    }
    let id = Uuid::new_v4();
    let session = Session {
        id,
        room_id: format!("{}:{id}", meeting.tenant_id),
        rtc_server_id: rtc_server_id.to_owned(),
    };
    sqlx::query(
        "INSERT INTO meeting_sessions (id, meeting_id, room_id, rtc_server_id, started_at, active_at)
         VALUES ($1, $2, $3, $4, $5, $5)",
    )
    .bind(id)
    .bind(meeting.id)
    .bind(&session.room_id)
    .bind(rtc_server_id)
    .bind(now)
    .execute(&mut *tx)
    .await?;
    tx.commit().await?;
    Ok(session)
}

/// Closes an open session. With `if_idle_since` only when nobody used it
/// since then. Returns whether this call closed it.
pub async fn close_session(
    db: &PgPool,
    id: Uuid,
    reason: EndReason,
    if_idle_since: Option<i64>,
) -> Result<bool, ApiError> {
    let reason = match reason {
        EndReason::Ended => "ended",
        EndReason::Stale => "stale",
    };
    let done = sqlx::query(
        "UPDATE meeting_sessions SET ended_at = $2, end_reason = $3
         WHERE id = $1 AND ended_at IS NULL AND ($4::bigint IS NULL OR active_at = $4)",
    )
    .bind(id)
    .bind(unix_now())
    .bind(reason)
    .bind(if_idle_since)
    .execute(db)
    .await?;
    Ok(done.rows_affected() == 1)
}

/// Marks an open session as in use; `false` when it is closed.
pub async fn touch_session(db: &PgPool, id: Uuid) -> Result<bool, ApiError> {
    let done = sqlx::query(
        "UPDATE meeting_sessions SET active_at = GREATEST(active_at, $2)
         WHERE id = $1 AND ended_at IS NULL",
    )
    .bind(id)
    .bind(unix_now())
    .execute(db)
    .await?;
    Ok(done.rows_affected() == 1)
}

/// Someone who joined, found by their rejoin key.
#[derive(Debug, FromRow)]
pub struct Rejoin {
    pub session_id: Uuid,
    pub room_id: String,
    pub rtc_server_id: String,
    pub ended_at: Option<i64>,
    pub tenant_id: Uuid,
    pub lobby_enabled: bool,
    pub guests_allowed: bool,
    pub identity: String,
    pub user_id: Option<Uuid>,
    pub name: String,
    pub role: String,
}

pub async fn rejoin(db: &PgPool, key_hash: &[u8]) -> Result<Option<Rejoin>, ApiError> {
    Ok(sqlx::query_as(
        "SELECT p.session_id, s.room_id, s.rtc_server_id, s.ended_at, m.tenant_id,
                m.lobby_enabled, m.guests_allowed AND t.guests_allowed AS guests_allowed,
                p.identity, p.user_id, p.name, p.role
         FROM session_participants p
         JOIN meeting_sessions s ON s.id = p.session_id
         JOIN meetings m ON m.id = s.meeting_id
         JOIN tenants t ON t.id = m.tenant_id
         WHERE p.rejoin_key_hash = $1",
    )
    .bind(key_hash)
    .fetch_optional(db)
    .await?)
}
