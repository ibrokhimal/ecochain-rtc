//! Room actor.
//!
//! Each room runs as one tokio task that owns all of its state: participants,
//! their str0m peers and the forwarding tables. Signaling connections and
//! the UDP dispatcher talk to it through channels only. Because a single task
//! processes every command in order, concurrent joins, duplicate requests and
//! a leave racing a reconnect are resolved deterministically without locks.

#[cfg(test)]
mod adaptation_tests;
mod audio;
mod captions;
mod collaboration;
mod keyframe;
mod lobby;
mod local_recording;
mod media;
mod moderation;
mod participant;
mod persistence;
mod recording;
mod video;

pub use participant::Connection;

use crate::{
    auth::{Claims, Role},
    config::Config,
    metrics::Metrics,
    protocol::{close_code, ErrorCode, Outbound, ProtocolError, SessionRequest},
    rooms::Rooms,
    sfu::{
        peer::PeerKind,
        udp::{Datagram, MediaSockets, RoomPackets},
    },
};
use audio::AudioSelector;
use participant::Participant;
use rand::{distributions::Alphanumeric, Rng};
use serde_json::{json, Value};
use std::{
    collections::HashMap,
    net::SocketAddr,
    sync::{atomic::Ordering, Arc, Weak},
    time::{Duration, Instant},
};
use tokio::sync::{mpsc, oneshot};

/// Rooms created through the admin API wait this long for the first join.
const UNUSED_ROOM_TTL: Duration = Duration::from_secs(15 * 60);

/// Housekeeping interval: grace expiry, offer timeouts, layer allocation.
const TICK: Duration = Duration::from_millis(500);

/// Result of a join, reported back to the signaling task.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum JoinOutcome {
    /// The socket is attached to a session. The response was already sent.
    Joined,
    /// Rejected. The error response was already sent.
    Rejected(ErrorCode),
}

/// Messages a room accepts.
pub enum RoomCommand {
    /// Apply a host-reviewed draft to an exact live meeting instance.
    ConfirmSummary {
        instance: String,
        identity: String,
        confirmation: crate::providers::SummaryConfirmation,
        reply: oneshot::Sender<Result<Value, ProtocolError>>,
    },
    /// Public live transcription status, with no credentials or audio paths.
    CaptionsStatus { state: Value },
    /// Newly transcribed, bounded utterance for all admitted clients.
    CaptionSegment { job_id: String, segment: Value },
    /// Recording worker status; playback artifacts are already persisted.
    RecordingStatus {
        /// Public job metadata, with no storage paths or encryption keys.
        state: Value,
    },
    /// Check a live member's rights before an image upload.
    AuthorizeImage {
        /// Exact meeting occurrence, not a reusable room name.
        instance: String,
        /// Verified token identity.
        identity: String,
        /// Upload authorization result.
        reply: oneshot::Sender<bool>,
    },
    /// Blocking persistence worker completed one pending commit.
    WorkspacePersisted {
        /// Whether the encrypted journal was fsynced.
        success: bool,
    },
    /// Test-only controller; absent from server binaries and wire protocol.
    #[cfg(test)]
    TestAdaptation {
        /// Participant whose policy is inspected.
        participant_id: String,
        /// None reads; Some(Some(kbps)) overrides; Some(None) clears override.
        estimate: Option<Option<u64>>,
        /// Snapshot of real room state.
        reply: oneshot::Sender<Value>,
    },
    /// Attach a socket to a new or resumed session.
    Join {
        /// Verified token claims.
        claims: Claims,
        /// Request id of the join message.
        request_id: String,
        /// Session to resume, if the client has one.
        resume: Option<String>,
        /// The socket.
        conn: Connection,
        /// Outcome for the signaling task.
        reply: oneshot::Sender<JoinOutcome>,
    },
    /// A request from a joined socket. The room sends the response.
    Request {
        /// Socket the request came from.
        conn: Connection,
        /// Request id.
        request_id: String,
        /// The request.
        request: SessionRequest,
    },
    /// The socket closed or timed out.
    Disconnected {
        /// Connection id.
        conn_id: u64,
    },
    /// End the room (admin API).
    End {
        /// Short reason sent to clients.
        reason: &'static str,
    },
    /// Summary for the admin API.
    Summary {
        /// Where to send the summary.
        reply: oneshot::Sender<Value>,
    },
}

/// Cheap, cloneable reference to a running room.
#[derive(Clone)]
pub struct RoomHandle {
    /// Room id.
    pub id: String,
    commands: mpsc::Sender<RoomCommand>,
}

impl RoomHandle {
    /// Sends a command. Returns `false` when the room already stopped.
    pub async fn send(&self, command: RoomCommand) -> bool {
        self.commands.send(command).await.is_ok()
    }

    /// Whether the room task stopped.
    pub fn is_closed(&self) -> bool {
        self.commands.is_closed()
    }

    /// Whether both handles point at the same room task.
    pub fn same_room(&self, other: &RoomHandle) -> bool {
        self.commands.same_channel(&other.commands)
    }
}

/// Shared services a room needs.
#[derive(Clone)]
pub struct RoomServices {
    /// Optional archive store; blocking calls run off the actor.
    pub vault: Option<Arc<crate::storage::Vault>>,
    /// Shared bounded external-provider HTTP concurrency.
    pub provider_slots: Arc<tokio::sync::Semaphore>,
    /// Configuration.
    pub config: Arc<Config>,
    /// Counters.
    pub metrics: Arc<Metrics>,
    /// UDP sockets.
    pub sockets: MediaSockets,
    /// Registry, to deregister on shutdown.
    pub rooms: Weak<Rooms>,
}

/// Starts a room task.
pub fn spawn(
    id: String,
    max_participants: usize,
    from_api: bool,
    lobby_enabled: bool,
    services: RoomServices,
) -> RoomHandle {
    let (commands_tx, commands_rx) = mpsc::channel(256);
    let (packets_tx, packets_rx) = mpsc::channel(8192);
    let handle = RoomHandle {
        id: id.clone(),
        commands: commands_tx.clone(),
    };
    services
        .metrics
        .rooms_active
        .fetch_add(1, Ordering::Relaxed);
    let audio = AudioSelector::new(services.config.rooms.max_forwarded_audio);
    let mut room = Room {
        id,
        max_participants,
        services,
        packets_tx,
        participants: Vec::new(),
        collaboration: collaboration::Collaboration::default(),
        persistence: Default::default(),
        lobby: Default::default(),
        local_recordings: Default::default(),
        recording: None,
        recording_state: Value::Null,
        recording_layers: Default::default(),
        captions: None,
        captions_state: Value::Null,
        members: Default::default(),
        commands: commands_tx.clone(),
        routes: HashMap::new(),
        forwarding: HashMap::new(),
        slots: HashMap::new(),
        forwarding_dirty: false,
        empty_since: Some(Instant::now()),
        empty_ttl_override: from_api.then_some(UNUSED_ROOM_TTL),
        audio,
        audio_generation: 0,
        speakers: Vec::new(),
        last_speakers_sent: None,
        speakers_due: None,
        keyframes_due: None,
        ended: false,
        #[cfg(test)]
        test_estimates: HashMap::new(),
    };
    room.collaboration.state["room_id"] = json!(room.id);
    room.collaboration.state["lobby_enabled"] = json!(lobby_enabled);
    tokio::spawn(room.run(commands_rx, packets_rx, handle.clone()));
    handle
}

pub(crate) struct Room {
    collaboration: collaboration::Collaboration,
    persistence: persistence::Persistence,
    lobby: lobby::Lobby,
    local_recordings: local_recording::LocalRecordings,
    recording: Option<crate::recording::RecordingHandle>,
    recording_state: Value,
    captions: Option<crate::providers::captions::CaptionHandle>,
    captions_state: Value,
    recording_layers: HashMap<String, (usize, Instant)>,
    members: std::collections::BTreeSet<String>,
    commands: mpsc::Sender<RoomCommand>,
    #[cfg(test)]
    test_estimates: HashMap<String, u64>,
    id: String,
    max_participants: usize,
    services: RoomServices,
    packets_tx: RoomPackets,
    participants: Vec<Participant>,
    /// Source address -> owning peer, learned from datagrams. Only a hint:
    /// every hit is verified with `Peer::accepts`.
    routes: HashMap<SocketAddr, (String, PeerKind)>,
    /// Track id -> ids of participants whose subscriber has it `Open`.
    /// Rebuilt lazily (see `forwarding_dirty`); `forward` re-verifies entries.
    forwarding: HashMap<String, Vec<String>>,
    /// Participant id -> position in `participants`, valid with `forwarding`;
    /// lookups re-check the id.
    slots: HashMap<String, usize>,
    /// Set wherever an `OutTrack` or subscriber peer changes.
    forwarding_dirty: bool,
    empty_since: Option<Instant>,
    empty_ttl_override: Option<Duration>,
    /// Decides which audio tracks are forwarded (the loudest N).
    audio: AudioSelector,
    /// `audio.generation()` when `speakers` was last computed.
    audio_generation: u64,
    /// Participant ids of the last `speakers.changed`, loudest first.
    speakers: Vec<String>,
    /// When the last `speakers.changed` was sent (throttle).
    last_speakers_sent: Option<Instant>,
    /// A speaker change held back by the throttle is sent at this time.
    speakers_due: Option<Instant>,
    /// Earliest deferred keyframe request of any track (may be stale-early).
    keyframes_due: Option<Instant>,
    ended: bool,
}

impl Room {
    async fn run(
        mut self,
        mut commands: mpsc::Receiver<RoomCommand>,
        mut packets: mpsc::Receiver<Datagram>,
        handle: RoomHandle,
    ) {
        tracing::info!(room = %self.id, "room started");
        let mut tick = tokio::time::interval(TICK);
        tick.set_missed_tick_behavior(tokio::time::MissedTickBehavior::Delay);
        let mut addresses = self.services.sockets.subscribe();
        addresses.mark_unchanged();
        while !self.ended {
            let deadline = self.next_timeout();
            // Set by the arm that woke the loop: time before that is waiting.
            let woke;
            tokio::select! {
                command = commands.recv() => match command {
                    Some(command) => {
                        woke = Instant::now();
                        self.handle_command(command)
                    }
                    None => break,
                },
                Some(datagram) = packets.recv() => {
                    woke = Instant::now();
                    self.handle_datagram(datagram);
                    // Drain what is already queued before polling peers, so a
                    // burst of packets is handled in one pass.
                    while let Ok(datagram) = packets.try_recv() {
                        self.handle_datagram(datagram);
                    }
                }
                _ = tokio::time::sleep_until(deadline.into()) => woke = Instant::now(),
                _ = tick.tick() => {
                    woke = Instant::now();
                    self.housekeeping()
                }
                Ok(()) = addresses.changed() => {
                    woke = Instant::now();
                    self.media_addresses_changed()
                }
            }
            self.drive();
            self.services
                .metrics
                .room_busy_micros_total
                .fetch_add(woke.elapsed().as_micros() as u64, Ordering::Relaxed);
        }

        // Deregister first so new joins create a fresh room instead of
        // queueing behind a room that is about to disappear.
        if let Some(rooms) = self.services.rooms.upgrade() {
            rooms.remove(&handle);
        }
        for index in (0..self.participants.len()).rev() {
            self.remove_participant(index, None);
        }
        self.finish_persistence(&mut commands).await;
        commands.close();
        while let Ok(command) = commands.try_recv() {
            if let RoomCommand::Join {
                conn,
                request_id,
                reply,
                ..
            } = command
            {
                let code = if self.ended_by_host() {
                    ErrorCode::RoomEnded
                } else {
                    ErrorCode::Unavailable
                };
                conn.send(response(
                    &request_id,
                    Err(ProtocolError::new(code, "room closed")),
                ));
                let _ = reply.send(JoinOutcome::Rejected(code));
            }
        }
        self.services
            .metrics
            .rooms_active
            .fetch_sub(1, Ordering::Relaxed);
        tracing::info!(room = %self.id, "room stopped");
    }

    fn ended_by_host(&self) -> bool {
        self.services
            .rooms
            .upgrade()
            .is_some_and(|rooms| rooms.is_ended(&self.id))
    }

    fn handle_command(&mut self, command: RoomCommand) {
        match command {
            RoomCommand::ConfirmSummary {
                instance,
                identity,
                confirmation,
                reply,
            } => {
                if self.collaboration.state["instance_id"] != instance {
                    let _ = reply.send(Err(ProtocolError::new(
                        ErrorCode::RoomNotFound,
                        "meeting instance is not live",
                    )));
                } else {
                    self.persist_summary(identity, confirmation, reply);
                }
            }
            RoomCommand::CaptionsStatus { state } => {
                if state["id"] != self.captions_state["id"] {
                    return;
                }
                if self.captions_state["status"] == "stopping" && state["status"] == "running" {
                    return;
                }
                self.captions_state = state.clone();
                if state["status"] == "ready" || state["status"] == "failed" {
                    self.captions = None;
                }
                self.broadcast(Outbound::event("captions.changed", state));
            }
            RoomCommand::CaptionSegment { job_id, segment } => {
                if self.captions_state["id"] == job_id {
                    self.broadcast(Outbound::event("captions.segment", segment));
                }
            }
            RoomCommand::RecordingStatus { state } => {
                if state["id"] != self.recording_state["id"] {
                    return;
                }
                if self.recording_state["status"] == "processing" && state["status"] == "recording"
                {
                    return;
                }
                self.recording_state = state.clone();
                if state["status"] == "ready" || state["status"] == "failed" {
                    self.recording = None;
                    self.recording_layers.clear();
                }
                self.broadcast(Outbound::event("recording.changed", state));
            }
            RoomCommand::AuthorizeImage {
                instance,
                identity,
                reply,
            } => {
                let allowed = self.collaboration.state["instance_id"] == instance
                    && self.participants.iter().any(|p| {
                        p.identity == identity
                            && p.conn.is_some()
                            && self
                                .collaboration
                                .allows_drawing(&p.id, p.role == Role::Host)
                    });
                let _ = reply.send(allowed);
            }
            RoomCommand::WorkspacePersisted { success } => self.workspace_persisted(success),
            #[cfg(test)]
            RoomCommand::TestAdaptation {
                participant_id,
                estimate,
                reply,
            } => {
                if let Some(estimate) = estimate {
                    if let Some(kbps) = estimate {
                        self.test_estimates.insert(participant_id.clone(), kbps);
                    } else {
                        self.test_estimates.remove(&participant_id);
                    }
                }
                if let Some(index) = self
                    .participants
                    .iter()
                    .position(|p| p.id == participant_id)
                {
                    self.allocate_layers(index);
                    let sub = self.participants[index].subscriber.as_ref();
                    let _ = reply.send(json!({
                        "estimate_kbps": sub.and_then(|s| s.estimate_kbps),
                        "video_frames_written": sub.map(|s| s.out.iter().map(|o| o.frames_written).sum::<u64>()),
                        "allocations": sub.map(|s| s.out.iter().filter(|o| o.kind == str0m::media::MediaKind::Video).map(|o| format!("{:?}", o.video.allocation)).collect::<Vec<_>>()),
                    }));
                } else {
                    let _ = reply.send(Value::Null);
                }
            }
            RoomCommand::Join {
                claims,
                request_id,
                resume,
                conn,
                reply,
            } => {
                if let Some(outcome) =
                    self.gate_join(&claims, resume.as_deref(), &conn, &request_id)
                {
                    let _ = reply.send(outcome);
                    return;
                }
                let result = self.join(&claims, resume.as_deref(), &conn);
                let outcome = match &result {
                    Ok(_) => JoinOutcome::Joined,
                    Err(e) => JoinOutcome::Rejected(e.code),
                };
                match result {
                    Ok((index, data)) => {
                        self.members.insert(claims.sub.clone());
                        self.persist_members();
                        conn.send(response(&request_id, Ok(data)));
                        // Events (subscriber offer) only after the response.
                        self.after_join(index);
                    }
                    Err(error) => {
                        self.services.metrics.join_failed(error.code);
                        conn.send(response(&request_id, Err(error)));
                    }
                }
                let _ = reply.send(outcome);
            }
            RoomCommand::Request {
                conn,
                request_id,
                request,
            } => {
                self.request(conn, request_id, request);
            }
            RoomCommand::Disconnected { conn_id } => self.disconnected(conn_id),
            RoomCommand::End { reason } => self.end(reason),
            RoomCommand::Summary { reply } => {
                let _ = reply.send(json!({
                    "room_id": self.id,
                    "max_participants": self.max_participants,
                    "participants": self.participants.iter().map(|p| json!({
                        "participant_id": p.id,
                        "identity": p.identity,
                        "connected": p.conn.is_some(),
                        "tracks": p.tracks.len(),
                    })).collect::<Vec<_>>(),
                }));
            }
        }
    }

    /// Attaches `conn` to a session. Rules (see docs/PROTOCOL.md, "Sessions"):
    ///
    /// * One seat per identity. A second connection of the same identity
    ///   never creates a second participant.
    /// * With the right `resume` session id the new socket takes over the
    ///   existing session; media keeps flowing.
    /// * Without it, the new connection *replaces* the old session: the old
    ///   socket gets `session.replaced` and its media is torn down.
    fn join(
        &mut self,
        claims: &Claims,
        resume: Option<&str>,
        conn: &Connection,
    ) -> Result<(usize, Value), ProtocolError> {
        if self.ended {
            return Err(ProtocolError::new(
                ErrorCode::RoomEnded,
                "the meeting has ended",
            ));
        }
        // Removed participants keep valid tokens until `exp`; the registry
        // remembers the removal, even across room re-creation.
        if self
            .services
            .rooms
            .upgrade()
            .is_some_and(|rooms| rooms.is_removed(&self.id, &claims.sub))
        {
            return Err(ProtocolError::new(
                ErrorCode::Forbidden,
                "removed from this meeting by the host",
            ));
        }
        let existing = self
            .participants
            .iter()
            .position(|p| p.identity == claims.sub);
        let (index, resumed) = match existing {
            Some(index) if resume == Some(self.participants[index].session_id.as_str()) => {
                let participant = &mut self.participants[index];
                if let Some(old) = participant.conn.replace(conn.clone()) {
                    old.send(Outbound::event(
                        "session.replaced",
                        json!({"reason": "resumed_elsewhere"}),
                    ));
                    old.send(Outbound::Close {
                        code: close_code::SESSION_REPLACED,
                        reason: "session resumed",
                    });
                }
                participant.disconnected_at = None;
                participant.name = claims.name.clone().unwrap_or_else(|| claims.sub.clone());
                participant.role = claims.role;
                participant.can_publish = claims.can_publish;
                participant.token_exp = participant.token_exp.max(claims.exp);
                self.services
                    .metrics
                    .resumes_total
                    .fetch_add(1, Ordering::Relaxed);
                (index, true)
            }
            Some(index) => {
                self.replace_session(index, claims, conn);
                self.services
                    .metrics
                    .joins_total
                    .fetch_add(1, Ordering::Relaxed);
                (index, false)
            }
            None => {
                if self.participants.len() >= self.max_participants {
                    return Err(ProtocolError::new(
                        ErrorCode::RoomFull,
                        format!("room allows {} participants", self.max_participants),
                    ));
                }
                let participant =
                    Participant::new(random_id("PA_"), claims, random_id("SE_"), conn.clone());
                self.participants.push(participant);
                self.forwarding_dirty = true;
                self.empty_since = None;
                self.empty_ttl_override = None;
                self.services
                    .metrics
                    .joins_total
                    .fetch_add(1, Ordering::Relaxed);
                self.services
                    .metrics
                    .participants_active
                    .fetch_add(1, Ordering::Relaxed);
                let index = self.participants.len() - 1;
                let info = self.participants[index].info();
                self.broadcast_except(
                    index,
                    Outbound::event("participant.joined", json!({"participant": info})),
                );
                (index, false)
            }
        };
        if resumed {
            let info = self.participants[index].info();
            self.broadcast_except(
                index,
                Outbound::event("participant.updated", json!({"participant": info})),
            );
        }

        let speakers: Vec<String> = self
            .current_speakers(Instant::now())
            .into_iter()
            .map(|(id, _)| id)
            .collect();
        let participant = &self.participants[index];
        let config = &self.services.config;
        let mut ice_servers = config.media.ice_servers.clone();
        if let Some(turn) = &config.media.turn {
            ice_servers.push(crate::turn::credentials(
                turn,
                &claims.sub,
                crate::auth::unix_now(),
            ));
        }
        let mut capabilities = vec!["work_tools_v1", "local_recording_v1"];
        if config.recording.is_some() {
            capabilities.push("recording_v1");
        }
        if config.providers.stt.is_some() {
            capabilities.push("captions_v1");
        }
        let data = json!({
            "protocol": crate::protocol::PROTOCOL_VERSION,
            "capabilities": capabilities,
            "captions": self.captions_state,
            "recording": self.recording_state,
            "local_recordings": self.local_recordings_for(&participant.id, participant.role),
            "meeting": self.collaboration.state,
            "lobby": if participant.role==Role::Host {self.lobby_snapshot()} else {json!({"waiting":[]})},
            "archive_manage_token": if self.services.vault.is_some() && participant.role==Role::Host {Some(crate::archive::issue_manage(config,self.collaboration.state["instance_id"].as_str().unwrap(),&claims.sub,86400))}else{None},
            "archive_token": self.services.vault.as_ref().map(|_|crate::archive::issue(config,self.collaboration.state["instance_id"].as_str().unwrap(),&claims.sub,86400)),
            "session_id": participant.session_id,
            "resumed": resumed,
            "participant": participant.info(),
            "participants": self.participants.iter()
                .filter(|p| p.id != participant.id)
                .map(Participant::info)
                .collect::<Vec<_>>(),
            "room": {
                "room_id": self.id,
                "max_participants": self.max_participants,
                "max_video_subscriptions": config.rooms.max_video_subscriptions,
            },
            "speakers": speakers,
            "ice_servers": ice_servers,
            "reconnect_grace_ms": config.rooms.reconnect_grace().as_millis() as u64,
            "heartbeat_interval_ms": crate::signaling::HEARTBEAT_INTERVAL.as_millis() as u64,
        });
        Ok((index, data))
    }

    /// Tears down the old session of an identity that joined again without
    /// a valid resume id. The participant id is kept so other clients never
    /// see the same person twice.
    fn replace_session(&mut self, index: usize, claims: &Claims, conn: &Connection) {
        self.close_media(index);
        let participant = &mut self.participants[index];
        if let Some(old) = participant.conn.replace(conn.clone()) {
            old.send(Outbound::event(
                "session.replaced",
                json!({"reason": "joined_elsewhere"}),
            ));
            old.send(Outbound::Close {
                code: close_code::SESSION_REPLACED,
                reason: "session replaced",
            });
        }
        let id = participant.id.clone();
        let previous_exp = participant.token_exp;
        *participant = Participant::new(id, claims, random_id("SE_"), conn.clone());
        // The older token of this identity may still be valid; a later
        // removal must cover it too.
        participant.token_exp = participant.token_exp.max(previous_exp);
        let info = participant.info();
        self.broadcast_except(
            index,
            Outbound::event("participant.updated", json!({"participant": info})),
        );
    }

    fn after_join(&mut self, index: usize) {
        // Limits sent while the socket was down are lost: send them again.
        for track in &mut self.participants[index].tracks {
            track.screen_bitrate.reset();
        }
        let participant = &self.participants[index];
        if participant.subscriber.is_none() {
            self.create_subscriber(index);
        } else if let Some(pending) = participant
            .subscriber
            .as_ref()
            .and_then(|s| s.pending.as_ref())
        {
            // The previous socket may have died before the offer arrived.
            participant.send(Outbound::event("subscriber.offer", pending.event.clone()));
        }
        // A replaced session unpublished its tracks; update the others.
        self.negotiate_all();
    }

    fn request(&mut self, conn: Connection, request_id: String, request: SessionRequest) {
        if self.pending_request(&conn, &request_id, &request) {
            return;
        }
        let Some(index) = self
            .participants
            .iter()
            .position(|p| p.conn.as_ref().is_some_and(|c| c.id == conn.id))
        else {
            conn.send(response(
                &request_id,
                Err(ProtocolError::new(
                    ErrorCode::NotJoined,
                    "socket is not attached to a session",
                )),
            ));
            return;
        };

        let dedup = request.needs_dedup();
        let fingerprint = if dedup {
            request_fingerprint(&request)
        } else {
            0
        };
        if dedup {
            if let Some(cached) = self.participants[index]
                .responses
                .get(&request_id, fingerprint)
            {
                conn.send(response(&request_id, cached.clone()));
                return;
            }
        }

        if self.services.vault.is_some()
            && matches!(&request,SessionRequest::MeetingAction{action} if action["type"]!="pointer" && !lobby::is_control(action))
        {
            self.persist_workspace(conn, request_id, request, fingerprint);
            return;
        }
        let result = self.execute(index, request);
        let (result, after) = match result {
            Ok((data, after)) => (Ok(data), after),
            Err(e) => (Err(e), After::Nothing),
        };
        if dedup {
            self.participants[index]
                .responses
                .put(request_id.clone(), fingerprint, result.clone());
        }
        conn.send(response(&request_id, result));

        match after {
            After::Nothing => {}
            After::Negotiate => self.negotiate_all(),
            After::Leave => {
                if let Some(conn) = &self.participants[index].conn {
                    conn.send(Outbound::Close {
                        code: close_code::NORMAL,
                        reason: "left",
                    });
                }
                self.remove_participant(index, Some("left"));
            }
            After::EndRoom => self.end("ended_by_host"),
            After::Remove(target) => {
                if let Some(target) = self.participants.iter().position(|p| p.id == target) {
                    if let Some(rooms) = self.services.rooms.upgrade() {
                        rooms.mark_removed(
                            &self.id,
                            &self.participants[target].identity,
                            self.participants[target].token_exp,
                        );
                    }
                    let participant = &self.participants[target];
                    participant.send(Outbound::event(
                        "removed",
                        json!({"reason": "removed_by_host"}),
                    ));
                    participant.send(Outbound::Close {
                        code: close_code::REMOVED,
                        reason: "removed",
                    });
                    self.remove_participant(target, Some("removed"));
                }
            }
        }
    }

    fn execute(
        &mut self,
        index: usize,
        request: SessionRequest,
    ) -> Result<(Value, After), ProtocolError> {
        match request {
            SessionRequest::MeetingSnapshot {} => {
                Ok((self.collaboration.state.clone(), After::Nothing))
            }
            SessionRequest::MeetingAction { action } => {
                if let Some(result) = self.lobby_request(index, &action) {
                    return result.map(|value| (value, After::Nothing));
                }
                if let Some(result) = self.captions_action(index, &action) {
                    return result.map(|value| (value, After::Nothing));
                }
                if let Some(result) = self.recording_action(index, &action) {
                    return result.map(|value| (value, After::Nothing));
                }
                if let Some(result) = self.local_recording_action(index, &action) {
                    return result.map(|value| (value, After::Nothing));
                }
                if let Some(result) = self.moderation_action(index, &action) {
                    return result.map(|value| (value, After::Nothing));
                }
                self.validate_meeting_action(index, &action)?;
                let participant = &self.participants[index];
                if action["type"] == "pointer" {
                    let event = self.collaboration.pointer(
                        &participant.id,
                        participant.role == Role::Host,
                        &action,
                    )?;
                    self.broadcast(Outbound::event("meeting.pointer", event));
                    return Ok((json!({}), After::Nothing));
                }
                let previous = self.collaboration.state.clone();
                let state = self.collaboration.apply(
                    &participant.id,
                    &participant.identity,
                    participant.role == Role::Host,
                    action,
                )?;
                for receiver in 0..self.participants.len() {
                    self.allocate_layers(receiver);
                }
                let change = collaboration::delta(&previous, &state);
                self.broadcast(Outbound::event("meeting.changed", change.clone()));
                Ok((change, After::Nothing))
            }
            // Normally answered by the signaling task; kept for completeness.
            SessionRequest::Ping {} => Ok((json!({}), After::Nothing)),
            SessionRequest::Leave {} => Ok((json!({}), After::Leave)),
            SessionRequest::RoomEnd {} => {
                self.require_host(index)?;
                Ok((json!({}), After::EndRoom))
            }
            SessionRequest::ParticipantRemove { participant_id } => {
                self.require_host(index)?;
                if participant_id == self.participants[index].id {
                    return Err(ProtocolError::new(
                        ErrorCode::BadRequest,
                        "use leave to remove yourself",
                    ));
                }
                if !self.participants.iter().any(|p| p.id == participant_id) {
                    return Err(ProtocolError::new(
                        ErrorCode::BadRequest,
                        "unknown participant",
                    ));
                }
                Ok((json!({}), After::Remove(participant_id)))
            }
            SessionRequest::PublisherOffer { sdp, tracks, reset } => {
                let answer = self.publisher_offer(index, &sdp, &tracks, reset)?;
                Ok((json!({"sdp": answer}), After::Negotiate))
            }
            SessionRequest::SubscriberAnswer { sdp, revision } => {
                self.subscriber_answer(index, &sdp, revision)?;
                Ok((json!({}), After::Negotiate))
            }
            SessionRequest::IceCandidate { target, candidate } => {
                let added = self.add_candidate(index, target, &candidate)?;
                Ok((json!({"added": added}), After::Nothing))
            }
            SessionRequest::IceRestart { target } => {
                self.ice_restart(index, target)?;
                Ok((json!({}), After::Negotiate))
            }
            SessionRequest::SubscriberReset {} => {
                self.reset_subscriber(index);
                Ok((json!({}), After::Negotiate))
            }
            SessionRequest::TrackMute { source, muted } => {
                if source == crate::protocol::TrackSource::Microphone && !muted {
                    self.participants[index].host_muted = false;
                }
                self.mute(index, source, muted)?;
                Ok((json!({}), After::Nothing))
            }
            SessionRequest::SubscriptionUpdate { changes } => {
                self.update_subscriptions(index, &changes)?;
                Ok((json!({}), After::Negotiate))
            }
        }
    }

    fn validate_meeting_action(&self, index: usize, action: &Value) -> Result<(), ProtocolError> {
        if action["type"] == "presentation.offer"
            && !self.participants.iter().any(|p| {
                Some(p.id.as_str()) == action["participant_id"].as_str()
                    && p.can_publish
                    && p.conn.is_some()
            })
        {
            return Err(ProtocolError::new(
                ErrorCode::BadRequest,
                "target cannot present",
            ));
        }
        if action["type"] == "task.put" {
            if let Some(identity) = action["assignee"].as_str().filter(|id| !id.is_empty()) {
                if !self.participants.iter().any(|p| p.identity == identity) {
                    return Err(ProtocolError::new(
                        ErrorCode::BadRequest,
                        "assignee is not a meeting member",
                    ));
                }
            }
        }
        if action["type"] == "presentation.begin" && !self.participants[index].can_publish {
            return Err(ProtocolError::new(
                ErrorCode::Forbidden,
                "publishing is not permitted",
            ));
        }
        Ok(())
    }

    fn require_host(&self, index: usize) -> Result<(), ProtocolError> {
        if self.participants[index].role == Role::Host {
            Ok(())
        } else {
            Err(ProtocolError::new(
                ErrorCode::Forbidden,
                "only the host can do this",
            ))
        }
    }

    fn disconnected(&mut self, conn_id: u64) {
        self.lobby_disconnected(conn_id);
        let Some(index) = self
            .participants
            .iter()
            .position(|p| p.conn.as_ref().is_some_and(|c| c.id == conn_id))
        else {
            // Already replaced, resumed elsewhere or removed.
            return;
        };
        let participant = &mut self.participants[index];
        participant.conn = None;
        participant.disconnected_at = Some(Instant::now());
        tracing::info!(room = %self.id, participant = %participant.id, "signaling lost, waiting for resume");
        let info = participant.info();
        self.broadcast_except(
            index,
            Outbound::event("participant.updated", json!({"participant": info})),
        );
    }

    fn end(&mut self, reason: &'static str) {
        self.end_lobby();
        if let Some(rooms) = self.services.rooms.upgrade() {
            rooms.mark_ended(&self.id);
        }
        for participant in &self.participants {
            participant.send(Outbound::event("room.ended", json!({"reason": reason})));
            participant.send(Outbound::Close {
                code: close_code::ROOM_ENDED,
                reason: "room ended",
            });
        }
        tracing::info!(room = %self.id, reason, "room ended");
        self.ended = true;
    }

    /// Removes a participant, its peers and every forwarding entry that
    /// points at it. `reason` is sent to the others; `None` skips the event
    /// (room shutdown).
    fn remove_participant(&mut self, index: usize, reason: Option<&str>) {
        self.close_media(index);
        let participant = self.participants.remove(index);
        let previous = self.collaboration.state.clone();
        if self.collaboration.remove_participant(&participant.id) {
            self.broadcast(Outbound::event(
                "meeting.changed",
                collaboration::delta(&previous, &self.collaboration.state),
            ));
            self.persist_members();
        }
        self.forwarding_dirty = true;
        self.forget_routes(&participant.id, None);
        self.services
            .metrics
            .participants_active
            .fetch_sub(1, Ordering::Relaxed);
        tracing::info!(room = %self.id, participant = %participant.id, reason = reason.unwrap_or("shutdown"), "participant left");
        if let Some(reason) = reason {
            let event = Outbound::event(
                "participant.left",
                json!({"participant_id": participant.id, "reason": reason}),
            );
            for other in &self.participants {
                other.send(event.clone());
            }
        }
        self.forget_local_recording(&participant.id);
        if self.participants.is_empty() {
            if let Some(recording) = &self.recording {
                recording.stop();
            }
            if let Some(captions) = &self.captions {
                captions.stop();
            }
            self.empty_since = Some(Instant::now());
        }
        self.negotiate_all();
    }

    fn housekeeping(&mut self) {
        self.expire_lobby();
        let now = Instant::now();
        let grace = self.services.config.rooms.reconnect_grace();
        while let Some(index) = self
            .participants
            .iter()
            .position(|p| p.disconnected_at.is_some_and(|at| now - at >= grace))
        {
            self.services
                .metrics
                .grace_expired_total
                .fetch_add(1, Ordering::Relaxed);
            self.remove_participant(index, Some("timeout"));
        }

        // Waiting guests only know this room: were it to close, a returning
        // host would get a new one without them. `expire_lobby` bounds the wait.
        if self.empty_since.is_some() && self.has_waiting_guests() {
            self.empty_since = Some(now);
        }
        let ttl = self
            .empty_ttl_override
            .unwrap_or_else(|| self.services.config.rooms.empty_room_ttl());
        if self.empty_since.is_some_and(|since| now - since >= ttl) {
            tracing::info!(room = %self.id, "closing empty room");
            self.ended = true;
            return;
        }

        self.media_housekeeping(now);
    }

    fn broadcast(&self, message: Outbound) {
        if let (
            Some(recording),
            Outbound::Event {
                kind: "meeting.changed",
                data,
            },
        ) = (&self.recording, &message)
        {
            recording.workspace(data);
        }
        for participant in &self.participants {
            participant.send(message.clone());
        }
    }

    fn broadcast_except(&self, index: usize, message: Outbound) {
        for (i, participant) in self.participants.iter().enumerate() {
            if i != index {
                participant.send(message.clone());
            }
        }
    }
}

/// Follow-up work after a response was sent.
enum After {
    Nothing,
    Negotiate,
    Leave,
    EndRoom,
    Remove(String),
}

fn response(id: &str, result: Result<Value, ProtocolError>) -> Outbound {
    Outbound::Response {
        id: id.to_owned(),
        result,
    }
}

/// Random id with a readable prefix, for example `PA_3kq9...`.
pub(crate) fn random_id(prefix: &str) -> String {
    let suffix: String = rand::thread_rng()
        .sample_iter(&Alphanumeric)
        .take(16)
        .map(char::from)
        .collect();
    format!("{prefix}{suffix}")
}

/// Content hash of a request, so a retried request (same id, same content)
/// is recognised and a reused id with other content is not.
fn request_fingerprint(request: &SessionRequest) -> u64 {
    use std::hash::{Hash, Hasher};
    let mut hasher = std::collections::hash_map::DefaultHasher::new();
    format!("{request:?}").hash(&mut hasher);
    hasher.finish()
}
