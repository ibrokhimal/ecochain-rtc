# Meet Backend Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Employees create meeting links through an API and guests join the real RTC room with the existing Meet app.

**Architecture:** One axum process with PostgreSQL. Employees are recognised by access tokens of an external OIDC provider; the backend opens rooms through the RTC admin API and signs RTC tokens. No network call runs inside a database transaction.

**Tech Stack:** Rust, axum 0.8, sqlx 0.8 (PostgreSQL), jsonwebtoken 9, reqwest 0.12. Development: PostgreSQL 16 and Keycloak in Docker.

**Spec:** `docs/superpowers/specs/2026-12-10-meet-backend-design.md`, contract in `docs/MEETING_LINKS.md`.

## Global Constraints

- Error body: `{"error":{"code":"link_not_found","message":"..."}}`; clients act on `code` only.
- OIDC: RS256 or ES256 only; `iss`, `aud`, `exp`, `nbf` checked; ±30 s skew; unknown `kid` refreshes keys at most once a minute.
- RTC token: HS256, 15 minutes, `sub` is `user:<users.id>` or `guest:<uuid>`; a link alone never gives `host`.
- `code`: 16 random bytes, base64url, 22 characters. `rejoin_key`: 32 random bytes, stored as SHA-256 only.
- `room_id` = `<tenant_id>:<session_id>`; rooms are opened with `reopen: false`.
- Never log bodies, `Authorization`, codes, tokens or keys.
- All times are Unix seconds in `BIGINT` columns.

## Review Focus

1. The same employee joins from two devices: both rejoin keys keep working, one identity.
2. A name made only of invisible characters, or with bidi overrides: refused as `name_required`.
3. A forged `X-Forwarded-For` from a client that is not a trusted proxy: ignored.
4. Join racing the idle sweeper: the joiner's session is never closed.
5. An `Authorization` header that is present but not `Bearer`: `login_required`, never a silent guest.

## Files (`backend/`)

| File | Responsibility |
| --- | --- |
| `migrations/0001_init.sql` | Schema |
| `src/config.rs` | TOML + environment secrets, production checks |
| `src/error.rs` | `ApiError` → status, code, `Retry-After` |
| `src/auth.rs` | `Oidc::verify(&str) -> Result<Principal, ApiError>` |
| `src/rtc.rs` | `RtcServer`: admin API client, token signing |
| `src/store.rs` | SQL |
| `src/meetings.rs` | Create, rotate, revoke |
| `src/join.rs` | Join, token refresh |
| `src/sweep.rs` | Idle sessions, retention |
| `src/http.rs`, `src/limit.rs` | Routes, client address, rate limits |
| `src/main.rs` | `serve`, `migrate`, `tenant add` |
| `tests/api.rs`, `tests/common/mod.rs` | Real PostgreSQL, fake OIDC and RTC |
| `tests/rtc.rs` | Real RTC server in process |
| `dev/` | Compose, Keycloak realm, development config |

### Task 1: Crate, configuration, schema, errors

**Produces:** `Config::load(&Path) -> anyhow::Result<Config>`, `Secret`, `ApiError::{code, status}`, `App { config, db, oidc, rtc, limits }`, `router(Arc<App>) -> Router`.

- [x] Tests: production refuses `http://` issuer, `ws://` RTC URL, `http://` public URL and inline secrets; `/healthz` is `ok`; `/readyz` is 200 with a database; unknown path gives `not_found`.
- [x] Implement; `cargo test` passes.

### Task 2: Employee tokens

**Produces:** `Principal { issuer, subject, name: Option<String>, org: Option<String>, meet: bool, admin: bool }`, `store::staff(&App, &Principal) -> Result<Option<Staff>, ApiError>`, `Staff { user_id, tenant_id, name, admin }`.

- [x] Tests through `POST /api/meetings`: RS256 and ES256 accepted; `login_required` for wrong key, issuer, audience, expired, future `nbf`, `alg: none`, HS256 signed with the public key, not `Bearer`; `auth_unavailable` when keys were never fetched; cached keys survive a provider outage; key rotation is picked up.
- [x] Implement with discovery at `<issuer>/.well-known/openid-configuration`, redirects off.

### Task 3: Meetings and links

**Produces:** `POST /api/meetings`, `POST /api/meetings/{id}/link/rotate`, `DELETE /api/meetings/{id}/link`; `meeting id` is `mt_<uuid simple>`.

- [x] Tests: URL is `<public>/j/<22 chars>`, tenant URL wins; title 1–200; past `expires_at` is `bad_request`; no `meet` access is `forbidden`; owner and `meet.admin` may rotate and revoke, a colleague gets `forbidden`, another tenant `not_found`.
- [x] Implement.

### Task 4: Join

**Produces:** `RtcServer::ensure_room(&self, room_id: &str, lobby: bool) -> Result<RoomState, ApiError>` with `RoomState::{Created, Running, Ended}`, `RtcServer::token(...)`, `store::open_session(...)`.

- [x] Tests: every row of the spec's §6 table, every code of `MEETING_LINKS.md` §4.2 except `license_limit`, roles (owner, colleague, `staff_can_host`, guest, other tenant), RTC claims, 20 parallel joins share one room, Review Focus 2, 3 and 5, rate limits.
- [x] Implement: lock the meeting row, find or insert the session and touch `active_at`, commit, then call RTC; on `Ended` close the session and start again, at most 3 times.

### Task 5: Token refresh and sweeper

- [x] Tests: same room, identity, role; employee without `Authorization` is `login_required`, as another employee `forbidden`; guest needs only the key; unknown key and ended room are `meeting_ended`; works after rotate and revoke; Review Focus 1 and 4; sweeper marks `ended` and `stale`, leaves running rooms, deletes participants after 30 days.
- [x] Implement. The sweeper closes a session only if `active_at` is unchanged, and deletes the probe room after that.

### Task 6: Real RTC server, development setup, documentation

- [x] `tests/rtc.rs`: a token from the backend joins; the lobby holds a guest; an ended meeting stays ended.
- [x] `dev/compose.yml` with PostgreSQL and Keycloak; a Keycloak token creates a meeting.
- [x] The Meet web build joins through a link in a browser.
- [x] `backend/README.md`; update `docs/MEETING_LINKS.md` as listed in the spec's §9.
- [x] `cargo fmt --check`, `cargo clippy --all-targets -- -D warnings`, `cargo test` pass.
