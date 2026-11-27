# Workplace meeting tools

Both `apps/meet` and `apps/messenger_demo` use the same SDK and UI. `MeetingView`
can be closed and reopened without ending the session. The results screen retains
archive access after leaving; a new meeting connection replaces that instance's
retained credentials.

## Use

- Share: choose a monitor or window preview. Switch source while sharing; failed
  capture leaves the old source intact. Pause hides the frame and stops SFU screen
  forwarding and recording. A fresh source gets a separate annotation history.
- Canvas: pen/highlighter, arrow/rectangle/ellipse, text/sticky/image, eraser,
  undo/redo, clear, laser, zoom/pan, fullscreen and PNG export. Drawings belong to
  the meeting's presentation canvas; they do not track scrolling within another app.
- Tools: shared notes, agenda and timer, decisions, assigned/dated tasks, polls,
  questions/votes/answers, hands, reactions and quick understanding feedback.
- Hosts: drawing permissions, presentation offers (the recipient chooses capture),
  waiting-room admission, locking, mute all/person, removal and room end.
  Sharing can be restricted to hosts and explicitly invited presenters. The same
  policy applies to boards; revocation clears an uninvited active stage and blocks
  legacy screen/audio forwarding. Pause gates both screen video and screen audio.
- Results: archived notes/tasks/decisions/boards, JSON/CSV export, recording playback,
  speaker-labelled transcripts and SRT export. Hosts can generate and edit a summary
  before explicitly applying its decisions/tasks, or review a Jira preview before
  creating an issue.

## Server setup

Existing media-only development configuration still works. Uncomment and adjust
optional sections in `server/config/production.example.toml`:

1. `[storage]`: persistent volume, `master_key_env` resolving to a base64 32-byte
   secret, and retention days (default 30). Back up volume and key separately.
   One server writer per volume is supported. This is not a distributed storage layer.
2. `[recording]`: FFmpeg executable, private bounded temp volume, duration/input-byte
   limits. H.264/VP8 video and Opus microphone audio are supported. FFmpeg prepares
   H.264 MP4 segments and mixed AAC audio; a browser player synchronizes the segments,
   rotations, board and annotation timeline. Temp media is plaintext during processing,
   then deleted. Startup removes only marked private worker directories and marks
   interrupted work failed. Pending Jira work becomes uncertain, never automatically
   retried as a new create.
3. `[providers.stt]`: HTTPS multipart transcription endpoint, API-key environment
   variable, supported model, JSON or verbose JSON response and optional language.
   Requires storage and the FFmpeg worker. Live captions send short audible audio
   chunks; recording transcription processes each known speaker's audio sources.
   JSON-only responses have chunk-level timestamps; verbose segments provide finer
   timing. Captions show a visible status to every connected participant.
4. `[providers.summary]`: HTTPS chat-completion endpoint, key environment variable
   and JSON-response-capable model. Notes or a ready transcript become a draft.
   The model cannot directly mutate the workspace or create external issues.
5. `[providers.jira]`: site origin, service email/token environment variable,
   allowed project keys, actual issue type ID/name and meeting-identity→account-ID
   mapping. Unmapped assignees are explicitly unassigned. This adapter supports
   site-origin `/rest/api/3` tokens, not scoped `api.atlassian.com/ex/jira` paths.

Model/provider names are explicit configuration choices. Provider HTTP calls have
bounded concurrency, timeouts, response sizes and no redirects. HTTPS is required
in production. No live provider account was used in repository verification.

## Authorization and durability

A meeting occurrence has its own UUID, independent of a reusable room name. An
admitted join receives `archive_token`; hosts also receive `archive_manage_token`
when storage is enabled. Tokens expire after 24 hours and use different derived
keys/issuers from live RTC credentials. The archive API checks admitted identity
membership on every read. A trusted backend can issue another read token through
`POST /v1/archive-tokens` with its admin key; that does not grant management access.
Do not treat possession of a live room JWT as archive membership.

Workspace mutations are authorized and serialized by the room actor, persisted by
a bounded blocking worker and acknowledged after fsync. Snapshots/journals, images,
job metadata and recording chunks are AES-256-GCM encrypted with wrapped per-file
keys. Final shutdown drains pending persistence after media teardown. A damaged
ciphertext fails closed. Retention purges all artifacts for an expired occurrence.

`meeting.changed` is a revisioned patch, including partial collection upserts and
remove IDs. Join/resume and `meeting.snapshot` carry a full snapshot. The SDK
ignores stale revisions and requests a snapshot on a gap. Full snapshots are bounded
at 10 MiB; deployments should account for a large join frame. Pointers/reactions
are ephemeral and excluded from archives.

Jira creation uses a durable task-keyed outbox. Preview approval includes a hash of
the exact payload and destination origin. The server saves `pending` before the
POST. Retries of pending/uncertain work only search by operation label and verify
its issue property; they never repeat the create request. A missing search result
remains uncertain and requires reconciliation. Confirmed summary application is
revision-bound and idempotent, including recovery when the final job-status write
fails after the workspace was saved.

## Bounds

Workspace: 10 MiB; actions: 32 KiB; stroke: 2048 points (UI batches ≤1800);
pointers: 20/s; reactions: 5/s. Images: PNG/JPEG only, 5 MiB upload, dimensions
≤8192, at most 32 images/page. Transcripts: 1 MiB text/10,000 segments. Jobs: 256
per occurrence, 4 MiB each, 16 MiB aggregate with space reserved for terminal
metadata. Recording defaults: 4 hours and 4 GiB encoded input; encrypted stream
artifacts permit bounded range reads without loading the entire file. Queue or
worker failure stops that background job while the live meeting continues.

## Verification and platform limits

Rust integration tests exercise multiple clients, authorization, drawing revisions,
deduplication, handoff, moderation, durable recovery, HTTP ranges and one-use browser
credentials. Local mock STT/summary/Jira servers verify requests, untrusted output,
explicit confirmation and uncertain/concurrent retries. FFmpeg tests use actual mux,
transcode and SFU audio. Flutter tests cover capture replacement/rollback, admission,
immutable patches, source picker, canvas and reviewed-management credentials.

macOS debug builds include native file selection and browser launch. A local browser
fixture was visually checked for board/text rendering, audio controls and speaker
subtitles. This fixture is not a real meeting recording. Live camera/window capture,
HiDPI alignment and two-device A/V clock quality still require device acceptance.
iOS Broadcast Extension and Android foreground screen-capture service remain the
existing platform integration work; desktop source selection does not implement
mobile system screen sharing. External STT/Jira accounts require deployment secrets
and an authorized test account before live acceptance.

## Final branch checks

The final repair pass passed 186 Rust tests (three opt-in media tests also passed
with real FFmpeg), 49 SDK tests and 29 UI tests. Rust Clippy with warnings denied
and both shared-package analyzers passed. Both apps have successful macOS debug
builds. The fresh reviewer reported five important issues before its service usage
limit interrupted the rest of the review; the author reproduced/fixed those issues
and completed focused self-review. This is not a complete independent approval.

Repairs cover cancelled-capture handoff, screen-audio pause, host sharing policy,
corrupted Jira outbox preservation and summary terminal-save quota failure. Two
additional reproduced fixes cover text-controller disposal after dialog transitions
and bounded MIME-checked image loading so drawing references cannot download whole
recording files into image buffers.
