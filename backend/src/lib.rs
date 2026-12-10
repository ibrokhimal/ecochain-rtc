//! Ecochain Meet backend: meetings, links and RTC tokens.
//!
//! The contract is `docs/MEETING_LINKS.md`.
//!
//! * [`config`]: TOML configuration, development vs. production rules.
//! * [`auth`]: employee access tokens of the external login system (OIDC).
//! * [`meetings`]: creating meetings, rotating and revoking links.
//! * [`join`]: joining by link and refreshing RTC tokens.
//! * [`rtc`]: admin API of the RTC server and RTC token signing.
//! * [`sweep`]: closes abandoned sessions, deletes old participant data.
//! * [`store`]: SQL. [`http`], [`limit`], [`error`]: the HTTP edge.

pub mod auth;
pub mod config;
pub mod error;
pub mod http;
pub mod join;
pub mod limit;
pub mod meetings;
pub mod rtc;
pub mod store;
pub mod sweep;

use config::Config;
use sqlx::PgPool;

/// Shared state.
pub struct App {
    pub config: Config,
    pub db: PgPool,
    pub oidc: auth::Oidc,
    /// Never empty. New sessions use the first one.
    pub rtc: Vec<rtc::RtcServer>,
    pub limits: limit::Limits,
}

impl App {
    pub fn new(config: Config, db: PgPool) -> anyhow::Result<Self> {
        let http = reqwest::Client::builder()
            .timeout(std::time::Duration::from_secs(5))
            // The admin key must not follow a redirect to another server.
            .redirect(reqwest::redirect::Policy::none())
            .build()?;
        Ok(Self {
            oidc: auth::Oidc::new(config.oidc.clone(), http.clone()),
            rtc: config
                .rtc_servers
                .iter()
                .map(|c| rtc::RtcServer::new(c.clone(), http.clone()))
                .collect(),
            limits: limit::Limits::default(),
            config,
            db,
        })
    }

    /// The RTC server a session was opened on.
    pub fn rtc(&self, id: &str) -> Result<&rtc::RtcServer, error::ApiError> {
        self.rtc.iter().find(|s| s.id() == id).ok_or_else(|| {
            tracing::error!(rtc_server = id, "RTC server of a session is not configured");
            error::ApiError::RtcUnavailable
        })
    }
}

/// Seconds since the Unix epoch.
pub fn unix_now() -> i64 {
    std::time::SystemTime::now()
        .duration_since(std::time::UNIX_EPOCH)
        .map_or(0, |d| d.as_secs() as i64)
}
