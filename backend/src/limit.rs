//! Request limits per minute, in memory: the backend runs as one process.

use crate::error::ApiError;
use std::{collections::HashMap, net::IpAddr, sync::Mutex, time::Instant};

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

/// The client address: the nearest hop that is not a trusted proxy. Anything
/// further left in `X-Forwarded-For` was written by the client itself.
pub fn client_ip(peer: IpAddr, forwarded: &str, trusted: &[IpAddr]) -> IpAddr {
    let mut ip = peer.to_canonical();
    for hop in forwarded.rsplit(',') {
        if !trusted.contains(&ip) {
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
    fn forwarded_address_is_believed_only_from_a_trusted_proxy() {
        let trusted = [ip("10.0.0.1"), ip("10.0.0.2")];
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
