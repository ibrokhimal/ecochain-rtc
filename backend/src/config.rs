//! Configuration: a TOML file plus secrets from environment variables. Inline
//! secrets and plain `http://` / `ws://` addresses are for development only.

use anyhow::{bail, ensure, Context};
use serde::Deserialize;
use std::{fmt, net::SocketAddr, path::Path};
use url::{Host, Url};

#[derive(Debug, Clone, Copy, PartialEq, Eq, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Mode {
    Development,
    Production,
}

/// A secret that never prints its value.
#[derive(Clone)]
pub struct Secret(String);

impl Secret {
    pub fn expose(&self) -> &str {
        &self.0
    }
}

impl fmt::Debug for Secret {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str("Secret(<redacted>)")
    }
}

#[derive(Debug, Clone)]
pub struct Config {
    pub mode: Mode,
    /// Base of meeting links unless the tenant has its own.
    pub public_meet_url: Url,
    /// Customer installation: every employee belongs to the only tenant.
    pub single_tenant: bool,
    /// How long names of participants are kept after a session ended.
    pub participant_retention_days: u32,
    pub http: HttpConfig,
    pub database_url: Secret,
    pub oidc: OidcConfig,
    pub rtc_servers: Vec<RtcServerConfig>,
    pub limits: LimitsConfig,
}

#[derive(Debug, Clone, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct HttpConfig {
    /// Plain HTTP listener; a reverse proxy terminates TLS.
    pub bind: SocketAddr,
    /// Proxies whose `X-Forwarded-For` is believed: addresses or networks
    /// such as `172.18.0.0/16`.
    #[serde(default)]
    pub trusted_proxies: Vec<crate::limit::Network>,
}

/// The login system that signs employee access tokens.
#[derive(Debug, Clone, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct OidcConfig {
    /// Exactly the `iss` claim; keys are found through its discovery document.
    pub issuer: String,
    /// Required `aud` of access tokens.
    pub audience: String,
    #[serde(default = "org_claim")]
    pub org_claim: String,
    #[serde(default = "access_claim")]
    pub access_claim: String,
}

fn org_claim() -> String {
    "org_id".into()
}
fn access_claim() -> String {
    "access".into()
}

#[derive(Debug, Clone)]
pub struct RtcServerConfig {
    pub id: String,
    /// Signaling address for apps: `wss://host/v1/rtc`.
    pub public_url: Url,
    /// Admin API base for this backend.
    pub admin_url: Url,
    /// `auth.issuer` of the RTC server.
    pub issuer: String,
    pub token_secret: Secret,
    pub admin_key: Secret,
}

/// Requests per minute.
#[derive(Debug, Clone, Deserialize)]
#[serde(deny_unknown_fields, default)]
pub struct LimitsConfig {
    pub per_ip: u32,
    pub unknown_codes_per_ip: u32,
    pub per_code: u32,
}

impl Default for LimitsConfig {
    fn default() -> Self {
        Self {
            per_ip: 120,
            unknown_codes_per_ip: 20,
            per_code: 300,
        }
    }
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
struct FileConfig {
    mode: Mode,
    public_meet_url: Url,
    #[serde(default)]
    single_tenant: bool,
    #[serde(default = "retention_days")]
    participant_retention_days: u32,
    http: HttpConfig,
    database: FileDatabase,
    oidc: OidcConfig,
    rtc_servers: Vec<FileRtcServer>,
    #[serde(default)]
    limits: LimitsConfig,
}

fn retention_days() -> u32 {
    30
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
struct FileDatabase {
    url_env: Option<String>,
    url: Option<String>,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
struct FileRtcServer {
    id: String,
    public_url: Url,
    admin_url: Url,
    issuer: String,
    token_secret_env: Option<String>,
    token_secret: Option<String>,
    admin_key_env: Option<String>,
    admin_key: Option<String>,
}

impl Config {
    pub fn load(path: &Path) -> anyhow::Result<Self> {
        let text =
            std::fs::read_to_string(path).with_context(|| format!("reading {}", path.display()))?;
        Self::parse(&text).with_context(|| format!("in {}", path.display()))
    }

    pub fn parse(text: &str) -> anyhow::Result<Self> {
        let file: FileConfig = toml::from_str(text)?;
        let mode = file.mode;
        let rtc_servers = file
            .rtc_servers
            .into_iter()
            .map(|s| {
                Ok(RtcServerConfig {
                    token_secret: secret(mode, "token_secret", s.token_secret_env, s.token_secret)?,
                    admin_key: secret(mode, "admin_key", s.admin_key_env, s.admin_key)?,
                    id: s.id,
                    public_url: s.public_url,
                    admin_url: s.admin_url,
                    issuer: s.issuer,
                })
            })
            .collect::<anyhow::Result<Vec<_>>>()?;
        let config = Self {
            mode,
            public_meet_url: file.public_meet_url,
            single_tenant: file.single_tenant,
            participant_retention_days: file.participant_retention_days,
            http: file.http,
            database_url: secret(
                mode,
                "database url",
                file.database.url_env,
                file.database.url,
            )?,
            oidc: file.oidc,
            rtc_servers,
            limits: file.limits,
        };
        config.validate()?;
        Ok(config)
    }

    fn validate(&self) -> anyhow::Result<()> {
        ensure!(!self.rtc_servers.is_empty(), "rtc_servers is empty");
        let issuer = Url::parse(&self.oidc.issuer).context("oidc.issuer")?;
        check_meet_url(self.mode, &self.public_meet_url).context("public_meet_url")?;
        let mut ids = std::collections::HashSet::new();
        for server in &self.rtc_servers {
            ensure!(ids.insert(&server.id), "duplicate RTC server {}", server.id);
            ensure!(
                matches!(server.public_url.scheme(), "ws" | "wss"),
                "public_url of RTC server {} must be wss://",
                server.id
            );
        }
        if self.mode == Mode::Development {
            return Ok(());
        }
        ensure!(issuer.scheme() == "https", "oidc.issuer must be https");
        for server in &self.rtc_servers {
            ensure!(
                server.public_url.scheme() == "wss",
                "public_url of RTC server {} must be wss://",
                server.id
            );
            // The admin key travels on this connection.
            ensure!(
                server.admin_url.scheme() == "https" || is_loopback(&server.admin_url),
                "admin_url of RTC server {} must be https or loopback",
                server.id
            );
            ensure!(
                server.token_secret.expose().len() >= 32,
                "token secret of RTC server {} is shorter than 32 characters",
                server.id
            );
        }
        Ok(())
    }
}

/// Checks the base of meeting links: an origin, https in production.
pub fn check_meet_url(mode: Mode, url: &Url) -> anyhow::Result<()> {
    ensure!(
        url.scheme() == "https" || (mode == Mode::Development && url.scheme() == "http"),
        "must be https"
    );
    ensure!(
        url.path() == "/"
            && url.query().is_none()
            && url.fragment().is_none()
            && url.username().is_empty()
            && url.password().is_none(),
        "must be an origin without a path"
    );
    Ok(())
}

fn is_loopback(url: &Url) -> bool {
    match url.host() {
        Some(Host::Ipv4(ip)) => ip.is_loopback(),
        Some(Host::Ipv6(ip)) => ip.is_loopback(),
        Some(Host::Domain(name)) => name == "localhost",
        None => false,
    }
}

fn secret(
    mode: Mode,
    what: &str,
    env: Option<String>,
    inline: Option<String>,
) -> anyhow::Result<Secret> {
    let value = match (env, inline) {
        (Some(name), None) => {
            std::env::var(&name).with_context(|| format!("{what}: variable {name}"))?
        }
        (None, Some(value)) if mode == Mode::Development => value,
        (None, Some(_)) => {
            bail!("{what}: inline secrets are for development only, use the _env key")
        }
        _ => bail!("{what}: set either the value or its _env key"),
    };
    ensure!(!value.is_empty(), "{what} is empty");
    Ok(Secret(value))
}

#[cfg(test)]
mod tests {
    use super::*;

    const PRODUCTION: &str = r#"
        mode = "production"
        public_meet_url = "https://meet.ecochain.uz"
        [http]
        bind = "127.0.0.1:8090"
        [database]
        url_env = "PATH"
        [oidc]
        issuer = "https://id.ecochain.uz/realms/ecochain"
        audience = "ecochain-meet"
        [[rtc_servers]]
        id = "rtc1"
        public_url = "wss://rtc.ecochain.uz/v1/rtc"
        admin_url = "https://rtc.ecochain.uz"
        issuer = "ecochain"
        token_secret_env = "PATH"
        admin_key_env = "PATH"
    "#;

    #[test]
    fn production_accepts_secure_settings() {
        Config::parse(PRODUCTION).unwrap();
    }

    #[test]
    fn production_refuses_insecure_settings() {
        for (from, to) in [
            ("https://meet.ecochain.uz", "http://meet.ecochain.uz"),
            ("https://meet.ecochain.uz", "https://meet.ecochain.uz/app"),
            ("https://id.ecochain.uz", "http://id.ecochain.uz"),
            ("wss://", "ws://"),
            ("admin_url = \"https", "admin_url = \"http"),
            ("admin_key_env = \"PATH\"", "admin_key = \"inline\""),
            ("url_env = \"PATH\"", "url = \"postgres://x\""),
        ] {
            let text = PRODUCTION.replacen(from, to, 1);
            assert_ne!(text, PRODUCTION);
            assert!(Config::parse(&text).is_err(), "{to}");
        }
    }

    #[test]
    fn secrets_are_not_printed() {
        let config = Config::parse(PRODUCTION).unwrap();
        assert!(!format!("{config:?}").contains(&std::env::var("PATH").unwrap()));
    }
}
