//! Who records the meeting to their own computer, and who may.
//!
//! The server cannot see such a recording; the official app announces it
//! before it starts and stops when the permission goes away. Nothing here is
//! archived: it ends with the participant.
use super::Room;
use crate::{
    auth::Role,
    protocol::{ErrorCode, Outbound, ProtocolError},
};
use serde_json::{json, Value};

#[derive(Clone, Copy, PartialEq, Eq)]
enum Status {
    /// Waits for a host.
    Requested,
    /// May record until the end of the meeting or until a host revokes it.
    Allowed,
    Recording,
}

struct Entry {
    participant_id: String,
    status: Status,
}

#[derive(Default)]
pub(super) struct LocalRecordings {
    /// Orders snapshots: a response may overtake an older event in the client.
    revision: u64,
    entries: Vec<Entry>,
}

impl LocalRecordings {
    fn status(&self, id: &str) -> Option<Status> {
        self.entries
            .iter()
            .find(|e| e.participant_id == id)
            .map(|e| e.status)
    }
    /// Returns whether anything changed.
    fn set(&mut self, id: &str, status: Option<Status>) -> bool {
        if self.status(id) == status {
            return false;
        }
        self.revision += 1;
        self.entries.retain(|e| e.participant_id != id);
        if let Some(status) = status {
            self.entries.push(Entry {
                participant_id: id.to_owned(),
                status,
            });
        }
        true
    }
}

impl Room {
    /// Everybody sees who records. Requests and permissions are only shown to
    /// hosts and the participant they belong to.
    pub(super) fn local_recordings_for(&self, viewer: &str, role: Role) -> Value {
        let entries: Vec<_> = self
            .local_recordings
            .entries
            .iter()
            .filter(|e| {
                e.status == Status::Recording || role == Role::Host || e.participant_id == viewer
            })
            .filter_map(|e| {
                let participant = self
                    .participants
                    .iter()
                    .find(|p| p.id == e.participant_id)?;
                Some(json!({
                    "participant_id": e.participant_id,
                    "name": participant.name,
                    "status": match e.status {
                        Status::Requested => "requested",
                        Status::Allowed => "allowed",
                        Status::Recording => "recording",
                    },
                }))
            })
            .collect();
        json!({ "revision": self.local_recordings.revision, "entries": entries })
    }

    fn broadcast_local_recordings(&self) {
        for participant in &self.participants {
            participant.send(Outbound::event(
                "local_recording.changed",
                self.local_recordings_for(&participant.id, participant.role),
            ));
        }
    }

    /// Call after `id` left the room.
    pub(super) fn forget_local_recording(&mut self, id: &str) {
        if self.local_recordings.set(id, None) {
            self.broadcast_local_recordings();
        }
    }

    pub(super) fn local_recording_action(
        &mut self,
        index: usize,
        action: &Value,
    ) -> Option<Result<Value, ProtocolError>> {
        let kind = action["type"].as_str()?.strip_prefix("local_recording.")?;
        let id = self.participants[index].id.clone();
        let role = self.participants[index].role;
        let host = role == Role::Host;
        let current = self.local_recordings.status(&id);
        let changed = match kind {
            // A host needs no permission and may start at once.
            "request" if host => false,
            "request" => {
                current.is_none() && self.local_recordings.set(&id, Some(Status::Requested))
            }
            "start" if host || matches!(current, Some(Status::Allowed | Status::Recording)) => {
                self.local_recordings.set(&id, Some(Status::Recording))
            }
            "start" => {
                return Some(Err(ProtocolError::new(
                    ErrorCode::Forbidden,
                    "a host has to allow recording",
                )))
            }
            // Also withdraws a request. A permission outlives one recording.
            "stop" => match current {
                Some(Status::Recording) if !host => {
                    self.local_recordings.set(&id, Some(Status::Allowed))
                }
                Some(Status::Allowed) => false,
                _ => self.local_recordings.set(&id, None),
            },
            // `allow: false` denies a request, or ends a recording.
            "respond" => {
                if let Err(error) = self.require_host(index) {
                    return Some(Err(error));
                }
                let (Some(target), Some(allow)) =
                    (action["participant_id"].as_str(), action["allow"].as_bool())
                else {
                    return Some(Err(ProtocolError::new(
                        ErrorCode::BadRequest,
                        "participant_id and allow required",
                    )));
                };
                match self.local_recordings.status(target) {
                    None => {
                        return Some(Err(ProtocolError::new(
                            ErrorCode::InvalidState,
                            "no such recording request",
                        )))
                    }
                    Some(Status::Requested) if allow => {
                        self.local_recordings.set(target, Some(Status::Allowed))
                    }
                    Some(_) if allow => false,
                    Some(_) => self.local_recordings.set(target, None),
                }
            }
            _ => {
                return Some(Err(ProtocolError::new(
                    ErrorCode::BadRequest,
                    "unknown local recording action",
                )))
            }
        };
        if changed {
            self.broadcast_local_recordings();
        }
        Some(Ok(self.local_recordings_for(&id, role)))
    }
}
