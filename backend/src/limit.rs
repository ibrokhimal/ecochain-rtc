//! Request limits per minute, in memory: the backend runs as one process.

use crate::error::ApiError;
use serde::{de, Deserialize, Deserializer};
use std::{collections::HashMap, net::IpAddr, str::FromStr, sync::Mutex, time::Instant};

const WINDOW_SECS: u64 = 60;

#[derive(Debug, Clone, PartialEq, Eq, Hash)]
pub enum Key {
    Ip(IpAddr),
    UnknownCode(IpAddr),
    Code(String),
}

pub struct Limits {
    state: Mutex<(Instant, HashMap<Key, u32>)>,
}

impl Default for Limits {
    fn default() -> Self {
        Self {
            state: Mutex::new((Instant::now(), HashMap::new())),
        }
    }
}

impl Limits {
    /// Counts one request; fails when `max` was already reached.
    pub fn hit(&self, key: Key, max: u32) -> Result<(), ApiError> {
        self.count(key, max, 1)
    }

    /// Fails when `max` was reached, without counting.
    pub fn check(&self, key: Key, max: u32) -> Result<(), ApiError> {
        self.count(key, max, 0)
    }

    fn count(&self, key: Key, max: u32, add: u32) -> Result<(), ApiError> {
        let mut state = self.state.lock().unwrap_or_else(|e| e.into_inner());
        let (started, counts) = &mut *state;
        if started.elapsed().as_secs() >= WINDOW_SECS {
            *started = Instant::now();
            counts.clear();
        }
        let used = counts.get(&key).copied().unwrap_or(0);
        if used >= max {
            return Err(ApiError::RateLimited(
                WINDOW_SECS - started.elapsed().as_secs(),
            ));
        }
        if add > 0 {
            counts.insert(key, used + add);
        }
        Ok(())
    }
}

/// An address or a range such as `172.18.0.0/16`.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Network {
    base: IpAddr,
    prefix: u8,
}

impl Network {
    pub fn contains(&self, ip: IpAddr) -> bool {
        let bits = |ip: IpAddr| -> Option<(u128, u8)> {
            Some(match (self.base, ip) {
                (IpAddr::V4(_), IpAddr::V4(v4)) => (u128::from(u32::from(v4)) << 96, 32),
                (IpAddr::V6(_), IpAddr::V6(v6)) => (u128::from(v6), 128),
                _ => return None,
            })
        };
        let (Some((base, _)), Some((ip, _))) = (bits(self.base), bits(ip)) else {
            return false;
        };
        let mask = u128::MAX
            .checked_shl(128 - u32::from(self.prefix))
            .unwrap_or(0);
        base & mask == ip & mask
    }
}

impl FromStr for Network {
    type Err = String;

    fn from_str(text: &str) -> Result<Self, String> {
        let error = || format!("not an address or a network: {text}");
        let (base, prefix) = text.split_once('/').unwrap_or((text, ""));
        let base: IpAddr = base.parse().map_err(|_| error())?;
        let max = if base.is_ipv4() { 32 } else { 128 };
        let prefix = match prefix {
            "" if !text.contains('/') => max,
            prefix => prefix
                .parse()
                .ok()
                .filter(|p| *p <= max)
                .ok_or_else(error)?,
        };
        Ok(Self { base, prefix })
    }
}

impl<'de> Deserialize<'de> for Network {
    fn deserialize<D: Deserializer<'de>>(deserializer: D) -> Result<Self, D::Error> {
        String::deserialize(deserializer)?
            .parse()
            .map_err(de::Error::custom)
    }
}

/// The client address: the nearest hop that is not a trusted proxy. Anything
/// further left in `X-Forwarded-For` was written by the client itself.
pub fn client_ip(peer: IpAddr, forwarded: &str, trusted: &[Network]) -> IpAddr {
    let mut ip = peer.to_canonical();
    for hop in forwarded.rsplit(',') {
        if !trusted.iter().any(|net| net.contains(ip)) {
            break;
        }
        match hop.trim().parse::<IpAddr>() {
            Ok(next) => ip = next.to_canonical(),
            Err(_) => break,
        }
    }
    match ip {
        // One IPv6 customer usually has a whole /64.
        IpAddr::V6(v6) => IpAddr::V6((u128::from(v6) & !u128::from(u64::MAX)).into()),
        v4 => v4,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn ip(text: &str) -> IpAddr {
        text.parse().unwrap()
    }

    #[test]
    fn networks() {
        let net = |text: &str| text.parse::<Network>().unwrap();
        assert!(net("172.18.0.0/16").contains(ip("172.18.255.3")));
        assert!(!net("172.18.0.0/16").contains(ip("172.19.0.1")));
        assert!(net("10.0.0.1").contains(ip("10.0.0.1")));
        assert!(!net("10.0.0.1").contains(ip("10.0.0.2")));
        assert!(net("0.0.0.0/0").contains(ip("8.8.8.8")));
        assert!(net("fd00::/8").contains(ip("fd12::1")));
        assert!(!net("fd00::/8").contains(ip("10.0.0.1")));
        for bad in [
            "172.18.0.0/33",
            "fd00::/129",
            "x",
            "10.0.0.0/",
            "10.0.0.0/a",
        ] {
            assert!(bad.parse::<Network>().is_err(), "{bad}");
        }
    }

    #[test]
    fn forwarded_address_is_believed_only_from_a_trusted_proxy() {
        let trusted = ["10.0.0.1".parse().unwrap(), "10.0.0.2/32".parse().unwrap()];
        let client = |peer, header| client_ip(ip(peer), header, &trusted);
        assert_eq!(client("10.0.0.1", "203.0.113.7"), ip("203.0.113.7"));
        assert_eq!(
            client("10.0.0.1", "203.0.113.7, 10.0.0.2"),
            ip("203.0.113.7")
        );
        assert_eq!(
            client("10.0.0.1", "1.1.1.1, 203.0.113.7"),
            ip("203.0.113.7")
        );
        assert_eq!(client("198.51.100.9", "203.0.113.7"), ip("198.51.100.9"));
        assert_eq!(client("10.0.0.1", "garbage"), ip("10.0.0.1"));
        assert_eq!(client("::ffff:10.0.0.1", "203.0.113.7"), ip("203.0.113.7"));
        assert_eq!(client("2001:db8::1", ""), client("2001:db8::2", ""));
    }

    #[test]
    fn limits_are_separate_per_key() {
        let limits = Limits::default();
        let a = || Key::Code("a".into());
        assert!(limits.hit(a(), 2).is_ok());
        assert!(limits.hit(a(), 2).is_ok());
        assert!(matches!(
            limits.hit(a(), 2),
            Err(ApiError::RateLimited(1..=60))
        ));
        assert!(limits.hit(Key::Code("b".into()), 2).is_ok());
        assert!(limits.check(a(), 3).is_ok());
    }
}
