//! Background housekeeping.
//!
//! When everybody leaves without ending a meeting, the RTC server closes the
//! room and nobody tells this backend. The RTC server remembers ended rooms
//! for 24 hours only, so idle sessions are settled well before that.

use crate::{
    error::ApiError,
    rtc::{RoomState, RtcServer},
    store::{self, EndReason},
    unix_now, App,
};
use sqlx::FromRow;
use std::{sync::Arc, time::Duration};
use uuid::Uuid;

const INTERVAL: Duration = Duration::from_secs(5 * 60);
pub const IDLE_SECS: i64 = 12 * 3600;

pub async fn run(app: Arc<App>) {
    let mut tick = tokio::time::interval(INTERVAL);
    tick.set_missed_tick_behavior(tokio::time::MissedTickBehavior::Delay);
    loop {
        tick.tick().await;
        sweep(&app).await;
    }
}

/// One round. Failures are logged and left for the next one.
pub async fn sweep(app: &App) {
    for rtc in &app.rtc {
        if let Err(error) = settle_idle(app, rtc).await {
            tracing::warn!(rtc_server = rtc.id(), ?error, "idle sessions not checked");
        }
    }
    let before = unix_now() - i64::from(app.config.participant_retention_days) * 24 * 3600;
    let deleted = sqlx::query(
        "DELETE FROM session_participants p USING meeting_sessions s
         WHERE s.id = p.session_id AND s.ended_at < $1",
    )
    .bind(before)
    .execute(&app.db)
    .await;
    if let Err(error) = deleted {
        tracing::error!(%error, "old participants not deleted");
    }
}

#[derive(FromRow)]
struct Idle {
    id: Uuid,
    room_id: String,
    active_at: i64,
    lobby_enabled: bool,
}

async fn settle_idle(app: &App, rtc: &RtcServer) -> Result<(), ApiError> {
    let running: Vec<String> = rtc.running_rooms().await?.into_iter().collect();
    let now = unix_now();
    sqlx::query(
        "UPDATE meeting_sessions SET active_at = GREATEST(active_at, $1)
         WHERE ended_at IS NULL AND rtc_server_id = $2 AND room_id = ANY($3)",
    )
    .bind(now)
    .bind(rtc.id())
    .bind(&running)
    .execute(&app.db)
    .await?;

    let idle: Vec<Idle> = sqlx::query_as(
        "SELECT s.id, s.room_id, s.active_at, m.lobby_enabled
         FROM meeting_sessions s JOIN meetings m ON m.id = s.meeting_id
         WHERE s.ended_at IS NULL AND s.rtc_server_id = $1 AND s.active_at <= $2",
    )
    .bind(rtc.id())
    .bind(now - IDLE_SECS)
    .fetch_all(&app.db)
    .await?;
    for session in idle {
        // Only creating the room tells "ended" from "empty". Somebody may join
        // right now and get this room, so it is opened with the real settings
        // and removed only if the session was still idle when closed.
        match rtc
            .ensure_room(&session.room_id, session.lobby_enabled)
            .await?
        {
            RoomState::Ended => {
                store::close_session(&app.db, session.id, EndReason::Ended, None).await?;
            }
            RoomState::Created => {
                let idle_since = Some(session.active_at);
                if store::close_session(&app.db, session.id, EndReason::Stale, idle_since).await? {
                    rtc.end_room(&session.room_id).await?;
                }
            }
            RoomState::Running => {}
        }
    }
    Ok(())
}
