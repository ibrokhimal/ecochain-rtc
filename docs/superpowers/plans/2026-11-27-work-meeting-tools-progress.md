# Execution ledger — plan: 2026-11-27-work-meeting-tools.md

Design approved on 2026-11-27; all eight tasks authorized. Inline execution.
Branch: feat/work-meeting-tools, base 2c953ac.
Ruling: Continue after plan without repeated approval of authorized scope.
Ruling: Track progress here to survive compaction; no unrelated changes.
Pre-flight: Tasks 1/2 share snapshot schema; Task 3/4 consume SDK API only.
Pre-flight: Tasks 5/7 share storage; no blocking I/O in media actor.
Pre-flight: Task 6 pending sessions cannot access media or snapshots.
Baseline: UI 23 tests passed. Rust sandbox denies loopback bind; rerun with escalation.
Task 1: in progress.

Checkpoint 2026-11-27:
- Live workspace implemented: authorized snapshots, annotation ownership/revisions,
  board pages, hands, polls, Q&A, agenda, notes, decisions, tasks; durable mode queues
  actions and acknowledges only after fsync outside media actor.
- Desktop source picker/switch, canvas tools, laser, zoom/fullscreen/PNG and workspace
  panel implemented. SDK state is deeply immutable and source replacement is transactional.
- Verified before archive work: Rust whole suite 130 passed; SDK 43 passed; UI 26 passed;
  both Flutter package analyzers clean. Added 6 collaboration + 2 vault tests passing;
  cargo clippy all targets clean after persistence integration.
- Storage core: AES-256-GCM envelope encryption, torn-journal recovery, bounded blobs,
  retention; optional storage config, instance-only archive key/issuer and image endpoints.
- Archive client/image UI added; latest analyzers and archive tests running.
- Tasks 1–4 mostly implemented, but final cross-client/native checks, reactions/feedback,
  presenter handoff and additional regression tests remain. Task 5 in progress (archive
  UI and API integration tests remaining). Tasks 6–8 not yet implemented: lobby/lock/mute,
  recording, STT/summary providers and Jira.
- No live deployment, no external account writes, no commits yet.

Further checkpoint:
- Canonical mutation responses/events now use field-level patches, not full snapshots.
  Ruling: this bounds fanout and response-cache memory for large whiteboards. Join and
  explicit meeting.snapshot still return full state; SDK recovers revision gaps.
- Archive-only token uses a derived signing key and separate issuer; live JWT cannot
  read archives, archive JWT cannot publish. PNG/JPEG uploads require live drawing rights.
- MeetingResults read-only UI added to both applications, including archived board pages.
- Lobby/lock/host-mute implemented; pending sockets are outside media participants;
  lock allows valid resumes and trusted hosts. All three host integration tests passed,
  including real SFU audio from an uncooperative legacy sender stopping until self-unmute.
- SDK waiting/leave test passed; admission-success and handoff tests added next.
- Reactions/feedback and consent-based presenter handoff implemented; UI needs final lint/tests.
- Important remaining work: recording worker/playback (Task 7), provider jobs and Jira
  (Task 8), final API/SDK/UI/native regression tests, docs/config examples and branch review.

Recording checkpoint (work continues):
- Added bounded recording worker, timestamped Matroska spools, Opus->AAC mix,
  H264 remux/VP8->H264 finalization, annotation timeline, secure transient spool cleanup.
- Matroska fixture test passed with actual FFmpeg/ffprobe for H264, VP8 and Opus,
  producing playable H264 MP4 and AAC M4A with decoded dimensions verified.
- Added SFU encoded-frame tap (after host-mute/screen-pause gates), best recently
  available simulcast encoding, rotation metadata and sender-report timing anchor.
- Added recording controls/capability/status to server and Flutter; archive browser
  player and one-use 60s native->browser handoff with scoped HttpOnly cookie.
- Long files use authenticated seekable 64 KiB encrypted chunks, served in bounded
  HTTP byte ranges. Membership cache avoids reloading whiteboards for every range.
- New real-SFU recording test and UI analyzer running. Last tool sessions:
  50010 (cargo recording --ignored), 61531 (Flutter UI analyze/dependency resolution).
- Browser player JS is implemented but not yet visually tested. Need API auth/range/
  handoff tests, final recording regression tests, cleanup/lint and native app builds.
- Task 8 still outstanding: live STT/subtitles, recording transcript, editable draft
  summaries and explicit Jira preview/submit with durable idempotency/uncertain-result handling.
- User said 'davom et' again; continue same authorized full scope without asking.

Ruling: Task 8's independent speech/summary HTTP adapter and Jira HTTP adapter are
implemented in parallel under dispatching-parallel-agents. Root owns shared provider
interfaces/config, live caption worker, job authorization/outbox and all UI integration.
This changes the execution arrangement only; scope/approval remain unchanged. Agents
must not edit shared modules/dependencies. Root integrates and runs the full suites.

Final integration checkpoint:
- Tasks 1–8 implemented in SDK, shared UI and Rust server. Added host-controlled
  live captions, recording transcript jobs, reviewed/editable summary application,
  Jira projects/preview/explicit submit and durable uncertain-result reconciliation.
- Separate host archive-management credentials; summary confirmation is atomic,
  revision-bound and idempotent. Jira approval hash covers exact payload and origin;
  stale previews cannot silently approve later edits or a changed Jira destination.
- Startup recovery marks interrupted jobs failed, pending Jira uncertain. Private
  plaintext spools use a fsynced marker and owner-only directories; cleanup only
  removes exact marked UUID directories. Jobs have count/aggregate limits with
  terminal status reserve. Room teardown drains final persistence outside live media.
- Verification observed: SDK 47 tests, UI 28 tests; full Rust suite 182 passed/3
  ignored, two ignored recording tests separately passed with actual FFmpeg.
  Live-caption FFmpeg test is being rerun after final stop-drain changes.
  Clippy all-targets -D warnings clean. SDK/UI/apps analyzers and native builds checked.
- Native meet macOS debug build succeeded after app pub get updated transitive
  file-selector/url-launcher plugins; messenger build running. Local browser fixture
  visually verified board/text, playback controls and speaker subtitles. It is not
  claimed as native capture or A/V clock acceptance.
- Ruling: full meeting snapshots stay bounded at 10 MiB in a single outbound frame,
  while all normal mutations use compact patches. This avoids snapshot assembly
  protocol complexity in this delivery; a large late join can briefly allocate a
  large frame. Documented in workplace guide; future chunking is compatible work.
- Ruling: use encrypted local single-writer archives and configured provider adapters,
  with no real external account writes/deploy. Live provider acceptance depends on
  secrets/test accounts; real desktop capture/HiDPI/A/V and existing mobile native
  screen-capture setup remain explicit device acceptance boundaries.
- Awaiting fresh whole-change review, any material fixes and final verification.
