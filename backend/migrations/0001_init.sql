-- Times are Unix seconds.

CREATE TABLE tenants (
    id              UUID PRIMARY KEY,
    -- Value of the organization claim in employee tokens.
    external_id     TEXT NOT NULL UNIQUE,
    name            TEXT NOT NULL,
    guests_allowed  BOOLEAN NOT NULL DEFAULT TRUE,
    public_meet_url TEXT
);

-- Employees seen so far. Accounts and passwords live in the login system.
CREATE TABLE users (
    id        UUID PRIMARY KEY,
    tenant_id UUID NOT NULL REFERENCES tenants (id),
    issuer    TEXT NOT NULL,
    subject   TEXT NOT NULL,
    name      TEXT NOT NULL,
    UNIQUE (issuer, subject)
);

CREATE TABLE meetings (
    id              UUID PRIMARY KEY,
    tenant_id       UUID NOT NULL REFERENCES tenants (id),
    owner_id        UUID NOT NULL REFERENCES users (id),
    title           TEXT NOT NULL,
    code            TEXT NOT NULL UNIQUE,
    code_revoked_at BIGINT,
    expires_at      BIGINT,
    recurring       BOOLEAN NOT NULL,
    guests_allowed  BOOLEAN NOT NULL,
    lobby_enabled   BOOLEAN NOT NULL,
    staff_can_host  BOOLEAN NOT NULL,
    created_at      BIGINT NOT NULL
);

CREATE TABLE meeting_sessions (
    id            UUID PRIMARY KEY,
    meeting_id    UUID NOT NULL REFERENCES meetings (id),
    room_id       TEXT NOT NULL UNIQUE,
    rtc_server_id TEXT NOT NULL,
    started_at    BIGINT NOT NULL,
    -- Last join, token refresh or sighting of the running room.
    active_at     BIGINT NOT NULL,
    ended_at      BIGINT,
    -- ended: closed by the host; stale: everybody left without ending it.
    end_reason    TEXT CHECK (end_reason IN ('ended', 'stale')),
    CHECK ((ended_at IS NULL) = (end_reason IS NULL))
);
CREATE UNIQUE INDEX one_open_session ON meeting_sessions (meeting_id) WHERE ended_at IS NULL;
CREATE INDEX sessions_by_meeting ON meeting_sessions (meeting_id);

-- One row per join: an employee on two devices has two keys and one identity.
CREATE TABLE session_participants (
    rejoin_key_hash BYTEA PRIMARY KEY,
    session_id      UUID NOT NULL REFERENCES meeting_sessions (id) ON DELETE CASCADE,
    identity        TEXT NOT NULL,
    user_id         UUID REFERENCES users (id),
    name            TEXT NOT NULL,
    role            TEXT NOT NULL CHECK (role IN ('host', 'participant')),
    joined_at       BIGINT NOT NULL
);
CREATE INDEX participants_by_session ON session_participants (session_id);
