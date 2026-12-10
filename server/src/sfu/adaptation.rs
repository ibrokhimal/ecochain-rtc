//! Per-subscriber bandwidth budgets and adaptation timing.

/// Shared startup estimate before the first transport feedback arrives.
pub const INITIAL_SUBSCRIBER_KBPS: u64 = 800;

/// Reserve transport overhead and eligible audio before allocating video.
pub fn video_budget(
    estimate_kbps: Option<u64>,
    microphone_count: usize,
    screen_audio_count: usize,
    max_forwarded_audio: usize,
) -> u64 {
    // Use u128 so even hostile/extreme inputs cannot overflow the reserve.
    let usable = u128::from(estimate_kbps.unwrap_or(INITIAL_SUBSCRIBER_KBPS)) * 85 / 100;
    let audio =
        (microphone_count.min(max_forwarded_audio) as u128 + screen_audio_count as u128) * 64;
    usable.saturating_sub(audio) as u64
}

use super::layers::{allocate, Allocation, VideoDemand, SCREEN_KBPS};
use std::{
    collections::HashMap,
    time::{Duration, Instant},
};

/// Hysteresis state scoped to one subscriber peer and keyed by track identity.
#[derive(Debug, Default)]
pub struct AdaptationState {
    current: HashMap<String, Allocation>,
    pending: Option<(Vec<(String, Allocation)>, Instant)>,
    previous_budget: Option<u64>,
}

impl AdaptationState {
    /// Degrade immediately, but recover only with sustained spare capacity.
    pub fn update(
        &mut self,
        requests: &[(&str, VideoDemand)],
        budget_kbps: u64,
        now: Instant,
    ) -> Vec<Allocation> {
        let demands: Vec<_> = requests.iter().map(|(_, demand)| *demand).collect();
        let desired = allocate(&demands, budget_kbps);
        let first = self.previous_budget.is_none();
        self.previous_budget = Some(budget_kbps);
        self.current
            .retain(|id, _| requests.iter().any(|(track, _)| *track == id));
        for ((id, _), &want) in requests.iter().zip(&desired) {
            let current = self
                .current
                .entry((*id).to_owned())
                .or_insert(Allocation::Paused);
            *current = if first {
                want
            } else {
                match (*current, want) {
                    (_, Allocation::Paused) | (Allocation::Paused, _) => Allocation::Paused,
                    (Allocation::Layer(a), Allocation::Layer(b)) => Allocation::Layer(a.min(b)),
                }
            };
        }
        // Reserve recovery margin before choosing layers. Allocating at the
        // hard budget and rejecting that whole allocation can starve an affordable
        // new base layer behind somebody else's unaffordable high-quality upgrade.
        let recovery_budget = (u128::from(budget_kbps) * 100 / 120) as u64;
        let desired = allocate(&demands, recovery_budget);
        let upgrade = requests.iter().zip(&desired).any(|((id, _), want)| {
            matches!(
                (self.current[*id], *want),
                (Allocation::Paused, Allocation::Layer(_))
            ) || matches!((self.current[*id], *want),
                (Allocation::Layer(current), Allocation::Layer(target)) if target > current)
        });
        if !upgrade {
            self.pending = None;
        } else {
            let mut key: Vec<_> = requests
                .iter()
                .zip(&desired)
                .map(|((id, _), &a)| ((*id).to_owned(), a))
                .collect();
            key.sort_by(|a, b| a.0.cmp(&b.0));
            let same = self
                .pending
                .as_ref()
                .is_some_and(|(previous, _)| *previous == key);
            if !same {
                self.pending = Some((key, now));
            }
            if self.pending.as_ref().is_some_and(|(_, since)| {
                now.saturating_duration_since(*since) >= Duration::from_secs(2)
            }) {
                for ((id, _), &want) in requests.iter().zip(&desired) {
                    self.current.insert((*id).to_owned(), want);
                }
                self.pending = None;
            }
        }
        requests.iter().map(|(id, _)| self.current[*id]).collect()
    }
}

/// Video budget left for a single-encoding screen after the other videos.
/// `None` when there is no such screen or it does not fit at all.
pub fn screen_share(
    demands: &[VideoDemand],
    chosen: &[Allocation],
    budget_kbps: u64,
) -> Option<u64> {
    let screens = demands.iter().filter(|d| d.is_elastic()).count() as u64;
    let others: u64 = demands
        .iter()
        .zip(chosen)
        .filter(|(d, _)| !d.is_elastic())
        .map(|(d, &a)| d.cost_kbps(a))
        .sum();
    let share = budget_kbps
        .saturating_sub(others)
        .checked_div(screens)?
        .min(*SCREEN_KBPS.end());
    (share >= *SCREEN_KBPS.start()).then_some(share)
}

/// Shortest time between a change and a following decrease.
const SCREEN_LOWER_INTERVAL: Duration = Duration::from_millis(500);
/// How long more capacity must last before the bitrate is raised.
const SCREEN_RAISE_AFTER: Duration = Duration::from_secs(2);
/// Limits are multiples of this, so small estimate changes send no events.
const SCREEN_STEP_KBPS: u64 = 100;

/// Bitrate limit the publisher of a single-encoding screen was told.
#[derive(Debug, Clone, Default)]
pub struct ScreenBitrate {
    limit: Option<(u64, Instant)>,
    /// Since when every target was above the limit, and the lowest of them.
    raise: Option<(Instant, u64)>,
}

impl ScreenBitrate {
    /// Takes the smallest share of all receivers (`None`: no receiver limits
    /// the screen) and returns a new limit when the publisher must be told.
    pub fn update(&mut self, share_kbps: Option<u64>, now: Instant) -> Option<u64> {
        let target = share_kbps.unwrap_or(*SCREEN_KBPS.end()) / SCREEN_STEP_KBPS * SCREEN_STEP_KBPS;
        let target = target.clamp(*SCREEN_KBPS.start(), *SCREEN_KBPS.end());
        let next = match self.limit {
            None => share_kbps.map(|_| target),
            Some((limit, changed)) if target < limit => {
                self.raise = None;
                (now.saturating_duration_since(changed) >= SCREEN_LOWER_INTERVAL).then_some(target)
            }
            Some((limit, _)) if target > limit => {
                let (since, lowest) = self.raise.unwrap_or((now, target));
                let lowest = lowest.min(target);
                self.raise = Some((since, lowest));
                (now.saturating_duration_since(since) >= SCREEN_RAISE_AFTER).then_some(lowest)
            }
            Some(_) => {
                self.raise = None;
                None
            }
        }?;
        self.limit = Some((next, now));
        self.raise = None;
        Some(next)
    }

    /// Forgets what the publisher was told, after its connection changed.
    pub fn reset(&mut self) {
        *self = Self::default();
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    use crate::{
        protocol::Quality,
        sfu::layers::{Allocation, VideoDemand},
    };
    use std::time::{Duration, Instant};

    fn camera() -> VideoDemand {
        VideoDemand {
            layers: 3,
            quality: Quality::High,
            screen: false,
            speaker: false,
        }
    }

    #[test]
    fn upgrades_only_after_headroom_and_two_stable_seconds() {
        let t = Instant::now();
        let mut c = AdaptationState::default();
        let req = [("a", camera())];
        assert_eq!(c.update(&req, 150, t), vec![Allocation::Layer(0)]);
        assert_eq!(c.update(&req, 599, t), vec![Allocation::Layer(0)]);
        assert_eq!(
            c.update(&req, 600, t + Duration::from_secs(10)),
            vec![Allocation::Layer(0)]
        );
        assert_eq!(
            c.update(&req, 600, t + Duration::from_millis(11999)),
            vec![Allocation::Layer(0)]
        );
        assert_eq!(
            c.update(&req, 600, t + Duration::from_secs(12)),
            vec![Allocation::Layer(1)]
        );
        assert_eq!(
            c.update(&req, 0, t + Duration::from_secs(13)),
            vec![Allocation::Paused]
        );
        assert_eq!(
            c.update(&req, 180, t + Duration::from_secs(14)),
            vec![Allocation::Paused]
        );
        assert_eq!(
            c.update(&req, 180, t + Duration::from_secs(16)),
            vec![Allocation::Layer(0)]
        );
    }

    #[test]
    fn adequate_but_wavering_capacity_does_not_starve_recovery() {
        let t = Instant::now();
        let req = [("a", camera())];
        let mut c = AdaptationState::default();
        c.update(&req, 150, t);
        c.update(&req, 700, t);
        c.update(&req, 690, t + Duration::from_secs(1));
        assert_eq!(
            c.update(&req, 680, t + Duration::from_secs(2)),
            vec![Allocation::Layer(1)]
        );
    }

    #[test]
    fn new_camera_is_admitted_without_waiting_for_unaffordable_high_upgrade() {
        let t = Instant::now();
        let mut c = AdaptationState::default();
        c.update(&[("a", camera())], 600, t);
        let req = [("a", camera()), ("b", camera())];
        c.update(&req, 1700, t);
        assert_eq!(
            c.update(&req, 1700, t + Duration::from_secs(2)),
            vec![Allocation::Layer(1), Allocation::Layer(1)]
        );
    }

    #[test]
    fn lower_budget_resets_pending_upgrade() {
        let t = Instant::now();
        let req = [("a", camera())];
        let mut c = AdaptationState::default();
        c.update(&req, 150, t);
        c.update(&req, 700, t);
        assert_eq!(
            c.update(&req, 590, t + Duration::from_secs(1)),
            vec![Allocation::Layer(0)]
        );
        assert_eq!(
            c.update(&req, 650, t + Duration::from_secs(2)),
            vec![Allocation::Layer(0)]
        );
        assert_eq!(
            c.update(&req, 650, t + Duration::from_secs(4)),
            vec![Allocation::Layer(1)]
        );
    }

    #[test]
    fn identities_survive_reordering_but_new_tracks_do_not_inherit_timers() {
        let t = Instant::now();
        let mut c = AdaptationState::default();
        c.update(&[("a", camera()), ("b", camera())], 300, t);
        c.update(&[("a", camera()), ("b", camera())], 1200, t);
        assert_eq!(
            c.update(
                &[("b", camera()), ("a", camera())],
                1200,
                t + Duration::from_secs(2)
            ),
            vec![Allocation::Layer(1); 2]
        );
        c.update(
            &[("b", camera()), ("c", camera())],
            3600,
            t + Duration::from_secs(3),
        );
        assert_eq!(
            c.update(&[("d", camera())], 1800, t + Duration::from_secs(4)),
            vec![Allocation::Paused]
        );
        assert_eq!(
            c.update(&[("d", camera())], 1800, t + Duration::from_secs(6)),
            vec![Allocation::Layer(2)]
        );
        assert_eq!(c.update(&[], 0, t + Duration::from_secs(7)), vec![]);
    }

    #[test]
    fn lower_requested_quality_applies_immediately_and_reset_is_fresh() {
        let t = Instant::now();
        let mut c = AdaptationState::default();
        c.update(&[("a", camera())], 1800, t);
        let low = VideoDemand {
            quality: Quality::Low,
            ..camera()
        };
        assert_eq!(c.update(&[("a", low)], 1800, t), vec![Allocation::Layer(0)]);
        let mut fresh = AdaptationState::default();
        assert_eq!(
            fresh.update(&[("a", camera())], 0, t),
            vec![Allocation::Paused]
        );
    }

    #[test]
    fn reserves_audio_and_transport_before_video() {
        assert_eq!(video_budget(None, 1, 0, 3), 616);
        assert_eq!(video_budget(Some(1000), 8, 1, 3), 594);
        assert_eq!(video_budget(Some(0), 1, 0, 3), 0);
        assert_eq!(video_budget(Some(100), 3, 1, 3), 0);
        assert_eq!(video_budget(Some(1000), 0, 0, 3), 850);
    }

    #[test]
    fn screen_share_is_what_other_videos_leave() {
        let screen = VideoDemand {
            layers: 0,
            screen: true,
            ..camera()
        };
        let chosen = [Allocation::Layer(0), Allocation::Layer(1)];
        let demands = [screen, camera()];
        assert_eq!(screen_share(&demands, &chosen, 1200), Some(700));
        assert_eq!(screen_share(&demands, &chosen, 9000), Some(1500));
        assert_eq!(screen_share(&demands, &chosen, 899), None);
        assert_eq!(
            screen_share(&[camera()], &[Allocation::Layer(0)], 9000),
            None
        );
    }

    #[test]
    fn screen_bitrate_drops_fast_and_rises_after_stable_capacity() {
        let t = Instant::now();
        let at = |ms| t + Duration::from_millis(ms);
        let mut b = ScreenBitrate::default();
        assert_eq!(b.update(None, t), None, "nobody watches yet");
        assert_eq!(b.update(Some(1500), t), Some(1500));
        assert_eq!(b.update(Some(700), at(100)), None, "rate limited");
        assert_eq!(b.update(Some(740), at(500)), Some(700));
        assert_eq!(b.update(Some(799), at(1100)), None, "same step");
        assert_eq!(b.update(Some(1400), at(2000)), None);
        assert_eq!(b.update(Some(900), at(3000)), None);
        assert_eq!(b.update(Some(1300), at(4000)), Some(900), "lowest seen");
        assert_eq!(b.update(Some(1300), at(5000)), None);
        assert_eq!(b.update(Some(900), at(6000)), None, "restarts the wait");
        assert_eq!(b.update(Some(1300), at(7000)), None);
        assert_eq!(b.update(None, at(9000)), Some(1300));
        b.reset();
        assert_eq!(b.update(Some(1300), at(9001)), Some(1300), "told again");
    }

    #[test]
    fn extreme_inputs_do_not_overflow() {
        assert_eq!(
            video_budget(Some(u64::MAX), usize::MAX, usize::MAX, usize::MAX),
            0
        );
        assert!(video_budget(Some(u64::MAX), 0, 0, 3) > u64::MAX / 2);
    }
}
