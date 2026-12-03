# Work Meeting Tools Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement task-by-task.

**Goal:** Deliver the approved workplace meeting tools in the existing SDK/UI and SFU.
**Architecture:** Rust room actor owns revisioned collaboration state and authority. SDK retains snapshots independent of widgets. Storage, recording and provider workers are outside media actor.
**Tech Stack:** Rust/Tokio/serde/str0m; Flutter/flutter_webrtc.
**Spec:** ../specs/2026-11-27-work-meeting-tools-design.md (approved).

## Global Constraints

- Preserve media/reconnect/session ownership; existing dark theme and Uzbek copy.
- Server derives author and enforces permissions/revisions before mutations.
- 20 cursor updates/s; 32 KiB operation; 2048 points/stroke; 10 MiB snapshot.
- No deploy or external account writes; missing provider configuration is explicit.
- Existing checkout, feature branch feat/work-meeting-tools; inline execution.

## Review Focus

- Source replacement failure/leave must preserve old stream or release stale capture.
- Snapshot/event handoff must ignore stale revisions and recover gaps.
- Forged author and revoked drawing permissions must be rejected on server.
- Paused presentation must not leak to viewers, late join or recording.
- Disk/provider failure must preserve live media and surface failed jobs.

## Task 1: Authoritative collaboration protocol

Files: server/src/room/collaboration.rs (new), protocol.rs, room/mod.rs;
server/tests/collaboration.rs (new).
Interfaces: MeetingSnapshot {}; MeetingAction { action: Value }; meeting.changed
with instance_id/revision and canonical snapshot; capability work_tools_v1.
- [ ] Write WebSocket tests: late join, forbidden policy change, invalid points,
      stale revisions, own undo, nonpresenter clear and duplicate requests.
- [ ] Run cargo test --test collaboration; expect unsupported request failure.
- [ ] Implement bounded reducer and actor integration, participant cleanup.
- [ ] Run integration and library tests; expect PASS.

## Task 2: SDK state and capture transaction

Files: new lib/src/meeting_state.dart, screen_source.dart and tests; session.dart/exports.
Interfaces: RtcMeetingState.fromJson, meetingState, supportsMeetingTools,
meetingAction(Map), listScreenSources(), switchScreenShare(String), setPresentationPaused(bool).
- [ ] Write parsing/immutability/stale revision/instance reset tests; run RED.
- [ ] Implement snapshot/event handling and action API; legacy capability fallback.
- [ ] Implement capture -> replace -> presentation commit, rollback and native-stop
      cleanup; test failure and leave while capturing.
- [ ] Run SDK flutter analyze/test; expect PASS.

## Task 3: Picker and collaborative canvas

Files: new UI screen_source_picker.dart, collaboration_canvas.dart,
annotation_toolbar.dart; meeting_view.dart and widget tests.
Consumes Task 2 APIs; normalized video coordinates exclude letterbox.
- [ ] Write picker/cancel, mapping, revocation, undo/redo, pause and zoom tests; run RED.
- [ ] Implement thumbnail picker/refresh/switch, drawing tools/laser/cursor TTL,
      own undo/redo, host clear and grant dialog.
- [ ] Implement local zoom/pan/fullscreen and PNG save dialog.
- [ ] Run UI tests/analyze and both app analyzers; expect PASS.

## Task 4: Workspace panels

Files: workspace reducer in room/collaboration.rs, SDK models and
UI meeting_tools_panel.dart plus reducer/integration/widget tests.
Actions: board.page.*, object.add/remove/restore, hand.set, reaction.send,
poll.create/vote/close, question.add/vote/answer, agenda.*, note.put,
decision.put, task.put (stable IDs and expected revisions).
- [ ] Write vote dedup, host rights, note conflict, agenda timer, assignee and
      reconnect tests; run RED.
- [ ] Implement whiteboard/pages/images/stickies, hands/reactions/polls/Q&A,
      agenda/timer, paragraph notes, decisions/tasks, JSON/CSV export.
- [ ] Run relevant Rust and Flutter suites; expect PASS.

## Task 5: Durable archive and attachments

Files: new storage.rs/archive.rs; config/http/auth/room; SDK archive API/UI.
Interfaces: bounded persistence writer, per-instance journal and encrypted
snapshot; archive-read tokens and stored membership; authenticated image upload.
- [ ] Write crash/replay/dedup/disk error, foreign token, image validation and
      retention tests; run RED.
- [ ] Implement nonblocking acknowledged durability, archive scope tokens,
      authenticated bounded upload/read and after-meeting/export views.
- [ ] Run storage/API/SDK suites; expect PASS.

## Task 6: Host controls and admission

Files: room/signaling/protocol/SDK plus host UI and tests.
Interfaces: room.lock, lobby.configure/admit/reject, participant.mute.
- [ ] Write pending media denial, lock/resume, host absence, legacy host-mute
      and forged controls tests; run RED.
- [ ] Implement pending sockets/admission gate, forwarding mute and host UI.
- [ ] Run signaling/resilience/media/SDK/UI suites; expect PASS.

## Task 7: Recording

Files: new recording worker/media tap; storage/HTTP/SDK/UI.
Interfaces: recording.start/stop/status, bounded encoded frame feed and timed
annotation events, negotiated H264/VP8+Opus; encrypted final artifacts.
- [ ] Write codec/overflow/stop/pause/sync/file-access tests; run RED.
- [ ] Define mux/transcode and clock mapping; implement stage playback layout,
      worker and encrypted artifact finalization.
- [ ] Run automated tests; inspect playable sample and synchronization.

## Task 8: Processing providers and Jira

Files: server provider adapters/config/jobs/API; SDK/UI transcript/summary/Jira.
Interfaces: timed STT segments, editable summary draft, Jira preview and explicit
submit with instance+task idempotency key; credentials server-side only.
- [ ] Write unavailable config, timeout/error, duplicate submit and confirmation
      tests; run RED.
- [ ] Implement configurable adapters/jobs, subtitles/transcript, summary draft,
      task editing, Jira project preview/submit.
- [ ] Run mock integration suite; live smoke only with configured test accounts.

## Final verification

- [ ] cargo fmt --check; cargo clippy --all-targets -- -D warnings; cargo test.
- [ ] flutter analyze/test in both packages and applications.
- [ ] Desktop build, two-client capture/annotation/reconnect tests.
- [ ] Fresh whole-change review, material fixes and affected checks.
- [ ] Update README/PROTOCOL/TESTING with measured results and limitations.
