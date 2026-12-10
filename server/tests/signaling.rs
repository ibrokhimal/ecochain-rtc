//! Signaling regressions: authentication, capacity, duplicates, resume, host
//! actions. Every test runs against a real in-process server.

mod common;

use ecochain_rtc_server::{auth::Role, bot::Bot, protocol::ErrorCode};
use serde_json::json;
use std::time::Duration;

const WAIT: Duration = Duration::from_secs(5);

#[tokio::test]
async fn rejects_invalid_and_foreign_tokens() {
    let server = common::start("").await;

    let mut client = server.signal().await;
    let error = client
        .request("join", json!({"token": "not-a-token"}))
        .await
        .unwrap_err();
    assert_eq!(error.code(), Some(ErrorCode::Unauthorized));
    assert_eq!(client.wait_closed(WAIT).await, Some(4003));

    // Correctly signed, but by somebody else's secret.
    let mut foreign = server.config.clone();
    foreign.auth.token_secret = ecochain_rtc_server::config::Secret::new("x".repeat(40));
    let token = common::token_with(&foreign, "room-a", "mallory", Role::Host, 3600);
    let mut client = server.signal().await;
    let error = client
        .request("join", json!({"token": token}))
        .await
        .unwrap_err();
    assert_eq!(error.code(), Some(ErrorCode::Unauthorized));

    // Valid token for room-a used to enter room-b.
    let token = server.token("room-a", "alice", Role::Participant);
    let mut client = server.signal().await;
    let error = client
        .request("join", json!({"token": token, "room": "room-b"}))
        .await
        .unwrap_err();
    assert_eq!(error.code(), Some(ErrorCode::Forbidden));

    let expired = common::token_with(&server.config, "room-a", "alice", Role::Participant, -600);
    let mut client = server.signal().await;
    let error = client
        .request("join", json!({"token": expired}))
        .await
        .unwrap_err();
    assert_eq!(error.code(), Some(ErrorCode::TokenExpired));

    // Requests before join are refused.
    let mut client = server.signal().await;
    let error = client.request("ping", json!({})).await.unwrap_err();
    assert_eq!(error.code(), Some(ErrorCode::NotJoined));

    assert_eq!(server.metric("ecochain_rtc_participants_active"), 0);
}

#[tokio::test]
async fn rejects_unsupported_protocol_version() {
    let server = common::start("").await;
    let mut client = server.signal().await;
    client
        .send_raw(r#"{"v":2,"type":"join","id":"1","data":{"token":"x"}}"#)
        .await
        .unwrap();
    let frame = client.next_frame(WAIT).await.unwrap();
    assert_eq!(frame["error"]["code"], "unsupported_version");
    assert_eq!(client.wait_closed(WAIT).await, Some(4000));
}

#[tokio::test]
async fn room_full_is_rejected() {
    let server = common::start("default_max_participants = 2").await;
    let mut clients = Vec::new();
    for name in ["a", "b"] {
        let mut client = server.signal().await;
        client
            .request(
                "join",
                json!({"token": server.token("full", name, Role::Participant)}),
            )
            .await
            .unwrap();
        clients.push(client);
    }
    let mut third = server.signal().await;
    let error = third
        .request(
            "join",
            json!({"token": server.token("full", "c", Role::Participant)}),
        )
        .await
        .unwrap_err();
    assert_eq!(error.code(), Some(ErrorCode::RoomFull));

    // A seat frees up after somebody leaves.
    clients[0].request("leave", json!({})).await.unwrap();
    let mut fourth = server.signal().await;
    fourth
        .request(
            "join",
            json!({"token": server.token("full", "c", Role::Participant)}),
        )
        .await
        .unwrap();
}

#[tokio::test]
async fn admin_api_sets_max_participants() {
    let server = common::start("auto_create = false").await;
    let client = reqwest_like_post(
        &server,
        "/v1/rooms",
        json!({"room_id": "board", "max_participants": 1}),
    )
    .await;
    assert_eq!(client, 201);

    let mut a = server.signal().await;
    a.request(
        "join",
        json!({"token": server.token("board", "a", Role::Host)}),
    )
    .await
    .unwrap();
    let mut b = server.signal().await;
    let error = b
        .request(
            "join",
            json!({"token": server.token("board", "b", Role::Participant)}),
        )
        .await
        .unwrap_err();
    assert_eq!(error.code(), Some(ErrorCode::RoomFull));

    let mut c = server.signal().await;
    let error = c
        .request(
            "join",
            json!({"token": server.token("missing", "c", Role::Participant)}),
        )
        .await
        .unwrap_err();
    assert_eq!(error.code(), Some(ErrorCode::RoomNotFound));
}

/// Minimal HTTP POST without an HTTP client dependency.
async fn reqwest_like_post(
    server: &common::TestServer,
    path: &str,
    body: serde_json::Value,
) -> u16 {
    use tokio::io::{AsyncReadExt, AsyncWriteExt};
    let mut stream = tokio::net::TcpStream::connect(server.server.http_addr)
        .await
        .unwrap();
    let body = body.to_string();
    let request = format!(
        "POST {path} HTTP/1.1\r\nHost: test\r\nAuthorization: Bearer {}\r\nContent-Type: application/json\r\nContent-Length: {}\r\nConnection: close\r\n\r\n{body}",
        common::ADMIN,
        body.len()
    );
    stream.write_all(request.as_bytes()).await.unwrap();
    let mut response = String::new();
    stream.read_to_string(&mut response).await.unwrap();
    response[9..12].parse().unwrap()
}

#[tokio::test]
async fn second_connection_of_same_identity_replaces_the_first() {
    let server = common::start("").await;
    let mut observer = server.signal().await;
    observer
        .request(
            "join",
            json!({"token": server.token("dup", "observer", Role::Participant)}),
        )
        .await
        .unwrap();

    let mut first = server.signal().await;
    let joined = first
        .request(
            "join",
            json!({"token": server.token("dup", "alice", Role::Participant)}),
        )
        .await
        .unwrap();
    let id = joined["participant"]["participant_id"].clone();
    let event = observer
        .wait_event("participant.joined", WAIT)
        .await
        .unwrap();
    assert_eq!(event["data"]["participant"]["participant_id"], id);

    // Same identity, no resume id (for example the app was reinstalled).
    let mut second = server.signal().await;
    let joined = second
        .request(
            "join",
            json!({"token": server.token("dup", "alice", Role::Participant)}),
        )
        .await
        .unwrap();
    assert_eq!(
        joined["participant"]["participant_id"], id,
        "same seat, same id"
    );
    assert_eq!(joined["resumed"], false);

    first.wait_event("session.replaced", WAIT).await.unwrap();
    assert_eq!(first.wait_closed(WAIT).await, Some(4001));

    // The observer never sees alice twice.
    let event = observer
        .wait_event("participant.updated", WAIT)
        .await
        .unwrap();
    assert_eq!(event["data"]["participant"]["participant_id"], id);
    assert!(observer
        .wait_event("participant.joined", Duration::from_millis(500))
        .await
        .is_err());
    assert_eq!(server.metric("ecochain_rtc_participants_active"), 2);
}

#[tokio::test]
async fn resume_keeps_the_session_and_grace_expiry_removes_it() {
    let server = common::start("reconnect_grace_secs = 2").await;
    let mut observer = server.signal().await;
    observer
        .request(
            "join",
            json!({"token": server.token("resume", "observer", Role::Participant)}),
        )
        .await
        .unwrap();

    let token = server.token("resume", "bob", Role::Participant);
    let mut bob = server.signal().await;
    let joined = bob.request("join", json!({"token": token})).await.unwrap();
    let session = joined["session_id"].as_str().unwrap().to_owned();
    let id = joined["participant"]["participant_id"].clone();
    observer
        .wait_event("participant.joined", WAIT)
        .await
        .unwrap();

    bob.drop_connection().await;
    let event = observer
        .wait_event("participant.updated", WAIT)
        .await
        .unwrap();
    assert_eq!(event["data"]["participant"]["connected"], false);

    let mut bob = server.signal().await;
    let joined = bob
        .request(
            "join",
            json!({"token": token, "resume_session_id": session}),
        )
        .await
        .unwrap();
    assert_eq!(joined["resumed"], true);
    assert_eq!(joined["participant"]["participant_id"], id);
    let event = observer
        .wait_event("participant.updated", WAIT)
        .await
        .unwrap();
    assert_eq!(event["data"]["participant"]["connected"], true);
    assert_eq!(server.metric("ecochain_rtc_resumes_total"), 1);

    // Now drop for longer than the grace period.
    bob.drop_connection().await;
    let event = observer
        .wait_event("participant.left", Duration::from_secs(6))
        .await
        .unwrap();
    assert_eq!(event["data"]["reason"], "timeout");
    assert_eq!(server.metric("ecochain_rtc_participants_active"), 1);
}

#[tokio::test]
async fn host_ends_meeting_and_late_joins_are_refused() {
    let server = common::start("").await;
    let mut guest = server.signal().await;
    guest
        .request(
            "join",
            json!({"token": server.token("end", "guest", Role::Participant)}),
        )
        .await
        .unwrap();
    let error = guest.request("room.end", json!({})).await.unwrap_err();
    assert_eq!(error.code(), Some(ErrorCode::Forbidden));

    let mut host = server.signal().await;
    host.request(
        "join",
        json!({"token": server.token("end", "host", Role::Host)}),
    )
    .await
    .unwrap();
    host.request("room.end", json!({})).await.unwrap();

    let event = guest.wait_event("room.ended", WAIT).await.unwrap();
    assert_eq!(event["data"]["reason"], "ended_by_host");
    assert_eq!(guest.wait_closed(WAIT).await, Some(4004));
    assert_eq!(host.wait_closed(WAIT).await, Some(4004));

    let mut late = server.signal().await;
    let error = late
        .request(
            "join",
            json!({"token": server.token("end", "guest", Role::Participant)}),
        )
        .await
        .unwrap_err();
    assert_eq!(error.code(), Some(ErrorCode::RoomEnded));
}

#[tokio::test]
async fn host_can_remove_participant_and_duplicate_requests_are_not_repeated() {
    let server = common::start("").await;
    let mut host = server.signal().await;
    host.request(
        "join",
        json!({"token": server.token("kick", "host", Role::Host)}),
    )
    .await
    .unwrap();
    let mut guest = server.signal().await;
    let joined = guest
        .request(
            "join",
            json!({"token": server.token("kick", "guest", Role::Participant)}),
        )
        .await
        .unwrap();
    let guest_id = joined["participant"]["participant_id"].clone();

    let data = json!({"participant_id": guest_id});
    host.request_with_id("kick-1", "participant.remove", data.clone())
        .await
        .unwrap();
    // A retry with the same request id gets the cached success instead of
    // "unknown participant".
    host.request_with_id("kick-1", "participant.remove", data)
        .await
        .unwrap();

    guest.wait_event("removed", WAIT).await.unwrap();
    assert_eq!(guest.wait_closed(WAIT).await, Some(4005));
    let left = host.wait_event("participant.left", WAIT).await.unwrap();
    assert_eq!(left["data"]["reason"], "removed");

    // The guest's token is still valid, but the room remembers the removal.
    let mut again = server.signal().await;
    let error = again
        .request(
            "join",
            json!({"token": server.token("kick", "guest", Role::Participant)}),
        )
        .await
        .unwrap_err();
    assert_eq!(error.code(), Some(ErrorCode::Forbidden));
    // Still refused after the room closes when empty and is re-created.
    host.request("leave", json!({})).await.unwrap();
    tokio::time::sleep(Duration::from_millis(2500)).await;
    assert_eq!(server.metric("ecochain_rtc_rooms_active"), 0);
    let mut later = server.signal().await;
    let error = later
        .request(
            "join",
            json!({"token": server.token("kick", "guest", Role::Participant)}),
        )
        .await
        .unwrap_err();
    assert_eq!(error.code(), Some(ErrorCode::Forbidden));
}

#[tokio::test]
async fn leaving_cleans_up_room_and_metrics() {
    let server = common::start("").await;
    let mut a = server.signal().await;
    a.request(
        "join",
        json!({"token": server.token("clean", "a", Role::Participant)}),
    )
    .await
    .unwrap();
    let mut b = server.signal().await;
    b.request(
        "join",
        json!({"token": server.token("clean", "b", Role::Participant)}),
    )
    .await
    .unwrap();
    assert_eq!(server.metric("ecochain_rtc_participants_active"), 2);
    assert_eq!(server.metric("ecochain_rtc_rooms_active"), 1);

    a.request("leave", json!({})).await.unwrap();
    assert_eq!(a.wait_closed(WAIT).await, Some(1000));
    let left = b.wait_event("participant.left", WAIT).await.unwrap();
    assert_eq!(left["data"]["reason"], "left");
    b.request("leave", json!({})).await.unwrap();

    // Empty room TTL is 1 s in tests.
    tokio::time::sleep(Duration::from_millis(2500)).await;
    assert_eq!(server.metric("ecochain_rtc_participants_active"), 0);
    assert_eq!(server.metric("ecochain_rtc_rooms_active"), 0);
    assert_eq!(server.metric("ecochain_rtc_connections_active"), 0);
}

/// Regression: a client that froze (modal permission dialog) may already
/// have applied an offer whose answer never arrived. The server must resend
/// that exact offer instead of building a different one, or WebRTC rejects
/// it with "order of m-lines ... doesn't match" and the subscriber is dead.
#[tokio::test]
async fn unanswered_offer_is_resent_unchanged() {
    let server = common::start("").await;
    let mut alice = server.signal().await;
    alice
        .request(
            "join",
            json!({"token": server.token("frozen", "alice", Role::Participant)}),
        )
        .await
        .unwrap();
    let first = alice.wait_event("subscriber.offer", WAIT).await.unwrap();

    // Meanwhile somebody joins and publishes audio: a change that must wait.
    let bob = ecochain_rtc_server::bot::Bot::start(server.bot("frozen", "bob"))
        .await
        .unwrap();

    let again = alice
        .wait_event("subscriber.offer", Duration::from_secs(15))
        .await
        .unwrap();
    assert_eq!(again["data"]["revision"], first["data"]["revision"]);
    assert_eq!(
        again["data"]["sdp"], first["data"]["sdp"],
        "same m-lines, same order"
    );
    bob.leave().await;
}

#[tokio::test]
async fn reused_request_id_after_resume_runs_the_new_request() {
    let server = common::start("").await;
    let token = server.token("reuse", "host", Role::Host);
    let mut host = server.signal().await;
    let joined = host.request("join", json!({"token": token})).await.unwrap();
    let session = joined["session_id"].as_str().unwrap().to_owned();

    let mut guests = Vec::new();
    for name in ["g1", "g2"] {
        let mut guest = server.signal().await;
        let joined = guest
            .request(
                "join",
                json!({"token": server.token("reuse", name, Role::Participant)}),
            )
            .await
            .unwrap();
        guests.push((guest, joined["participant"]["participant_id"].clone()));
    }
    let (mut g1, g1_id) = guests.remove(0);
    let (mut g2, g2_id) = guests.remove(0);

    host.request_with_id("r2", "participant.remove", json!({"participant_id": g1_id}))
        .await
        .unwrap();
    g1.wait_event("removed", WAIT).await.unwrap();

    // A client whose id counter restarts on the new socket sends "r2" again,
    // for a different request. It must run, not get the cached answer.
    host.drop_connection().await;
    let mut host = server.signal().await;
    host.request(
        "join",
        json!({"token": token, "resume_session_id": session}),
    )
    .await
    .unwrap();
    host.request_with_id("r2", "participant.remove", json!({"participant_id": g2_id}))
        .await
        .unwrap();
    g2.wait_event("removed", WAIT).await.unwrap();
}

#[tokio::test]
async fn join_response_contains_turn_credentials() {
    let server = common::start_with_media(
        r#"ice_servers = [{ urls = ["stun:stun.example.com:3478"] }]
turn = { urls = ["turns:turn.example.com:443?transport=tcp"], secret = "turn-shared-secret", ttl_secs = 600 }"#,
    )
    .await;
    let mut client = server.signal().await;
    let joined = client
        .request(
            "join",
            json!({"token": server.token("turn", "alice", Role::Participant)}),
        )
        .await
        .unwrap();
    let servers = joined["ice_servers"].as_array().unwrap();
    assert_eq!(servers.len(), 2, "{servers:?}");
    assert_eq!(servers[0]["urls"][0], "stun:stun.example.com:3478");
    assert_eq!(
        servers[1]["urls"][0],
        "turns:turn.example.com:443?transport=tcp"
    );
    let username = servers[1]["username"].as_str().unwrap();
    assert!(username.ends_with(":alice"), "{username}");
    let expiry: u64 = username.split(':').next().unwrap().parse().unwrap();
    assert!(expiry > ecochain_rtc_server::auth::unix_now());
    assert!(!servers[1]["credential"].as_str().unwrap().is_empty());
}

/// Dropping the subscription of a track that is already gone (its publisher
/// left or rejoined) must not reject the other changes of the request.
#[tokio::test]
async fn unsubscribing_a_gone_track_does_not_block_other_changes() {
    let server = common::start("").await;
    let mut options = server.bot("gone", "alice");
    options.audio = false;
    let alice = Bot::start(options).await.unwrap();
    let mut bob = server.signal().await;
    let find = |p: &serde_json::Value| {
        p["tracks"]
            .as_array()
            .into_iter()
            .flatten()
            .find(|t| t["kind"] == "video")
            .map(|t| t["track_id"].clone())
    };
    let joined = bob
        .request(
            "join",
            json!({"token": server.token("gone", "bob", Role::Participant)}),
        )
        .await
        .unwrap();
    let mut track = find(&joined["participants"][0]);
    while track.is_none() {
        let event = bob.wait_event("participant.updated", WAIT).await.unwrap();
        track = find(&event["data"]["participant"]);
    }
    let track = track.unwrap();
    bob.request(
        "subscription.update",
        json!({"changes": [
            {"track_id": "TR_gone", "subscribed": false},
            {"track_id": track, "subscribed": true, "quality": "high"},
        ]}),
    )
    .await
    .expect("gone track is ignored");
    // Subscribing to an unknown track is still an error.
    let error = bob
        .request(
            "subscription.update",
            json!({"changes": [{"track_id": "TR_gone", "subscribed": true}]}),
        )
        .await
        .unwrap_err();
    assert_eq!(error.code(), Some(ErrorCode::BadRequest));
    alice.leave().await;
}

/// `POST /v1/rooms` as a backend calls it: status and JSON body.
async fn create_room(
    server: &common::TestServer,
    body: serde_json::Value,
) -> (u16, serde_json::Value) {
    let response = reqwest::Client::new()
        .post(server.http_url("/v1/rooms"))
        .bearer_auth(common::ADMIN)
        .json(&body)
        .send()
        .await
        .unwrap();
    (response.status().as_u16(), response.json().await.unwrap())
}

/// Joins `room` as host and ends it for everybody.
async fn host_ends(server: &common::TestServer, room: &str) {
    let mut host = server.signal().await;
    host.request(
        "join",
        json!({"token": server.token(room, "host", Role::Host)}),
    )
    .await
    .unwrap();
    host.request("room.end", json!({})).await.unwrap();
    assert_eq!(host.wait_closed(WAIT).await, Some(4004));
}

#[tokio::test]
async fn guest_arriving_before_the_host_waits_when_room_is_created_with_lobby() {
    let server = common::start("auto_create = false").await;
    let (status, _) =
        create_room(&server, json!({"room_id": "early", "lobby_enabled": true})).await;
    assert_eq!(status, 201);

    let mut guest = server.signal().await;
    let waiting = guest
        .request(
            "join",
            json!({"token": server.token("early", "guest", Role::Participant)}),
        )
        .await
        .unwrap();
    assert_eq!(waiting["waiting"], true);

    let mut host = server.signal().await;
    let joined = host
        .request(
            "join",
            json!({"token": server.token("early", "host", Role::Host)}),
        )
        .await
        .unwrap();
    assert_eq!(joined["meeting"]["lobby_enabled"], true);
    let pending = host
        .request("meeting.action", json!({"action": {"type": "lobby.list"}}))
        .await
        .unwrap();
    host.request(
        "meeting.action",
        json!({"action": {"type": "lobby.admit", "id": pending["waiting"][0]["id"]}}),
    )
    .await
    .unwrap();
    guest.wait_event("lobby.admitted", WAIT).await.unwrap();
}

#[tokio::test]
async fn create_without_reopen_leaves_an_ended_room_ended() {
    let server = common::start("auto_create = false").await;
    let body = json!({"room_id": "once", "reopen": false});
    assert_eq!(create_room(&server, body.clone()).await.0, 201);
    host_ends(&server, "once").await;

    let (status, error) = create_room(&server, body).await;
    assert_eq!(status, 409);
    assert_eq!(error["code"], "room_ended");

    let mut late = server.signal().await;
    let error = late
        .request(
            "join",
            json!({"token": server.token("once", "guest", Role::Participant)}),
        )
        .await
        .unwrap_err();
    assert_eq!(error.code(), Some(ErrorCode::RoomEnded));
}

/// Callers that predate `reopen` rely on create bringing an ended id back.
#[tokio::test]
async fn create_reopens_an_ended_room_by_default() {
    let server = common::start("auto_create = false").await;
    assert_eq!(
        create_room(&server, json!({"room_id": "again"})).await.0,
        201
    );
    host_ends(&server, "again").await;

    // The old room task may still be shutting down right after the close.
    let deadline = tokio::time::Instant::now() + WAIT;
    while create_room(&server, json!({"room_id": "again"})).await.0 != 201 {
        assert!(tokio::time::Instant::now() < deadline, "never reopened");
        tokio::time::sleep(Duration::from_millis(20)).await;
    }
    let mut guest = server.signal().await;
    guest
        .request(
            "join",
            json!({"token": server.token("again", "guest", Role::Participant)}),
        )
        .await
        .unwrap();
}

#[tokio::test]
async fn create_room_conflicts_carry_distinct_codes() {
    let server = common::start("auto_create = false").await;
    let body = json!({"room_id": "busy", "reopen": false});
    assert_eq!(create_room(&server, body.clone()).await.0, 201);

    let (status, error) = create_room(&server, body).await;
    assert_eq!(status, 409);
    assert_eq!(error["code"], "room_exists");

    let (status, error) =
        create_room(&server, json!({"room_id": "huge", "max_participants": 0})).await;
    assert_eq!(status, 409);
    assert_eq!(error["code"], "invalid_max_participants");
}
