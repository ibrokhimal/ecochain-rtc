mod common;
use ecochain_rtc_server::{auth::Role, protocol::ErrorCode};
use serde_json::json;
use std::time::Duration;

#[tokio::test]
async fn lobby_has_no_media_or_workspace_before_host_admits() {
    let server = common::start("").await;
    let mut host = server.signal().await;
    host.request(
        "join",
        json!({"token":server.token("lobby","host",Role::Host)}),
    )
    .await
    .unwrap();
    host.request(
        "meeting.action",
        json!({"action":{"type":"lobby.configure","enabled":true}}),
    )
    .await
    .unwrap();
    let mut guest = server.signal().await;
    let waiting = guest
        .request(
            "join",
            json!({"token":server.token("lobby","guest",Role::Participant)}),
        )
        .await
        .unwrap();
    assert_eq!(waiting["waiting"], true);
    assert!(waiting.get("meeting").is_none());
    assert!(waiting.get("participants").is_none());
    assert!(waiting.get("archive_token").is_none());
    assert_eq!(
        guest
            .request("meeting.snapshot", json!({}))
            .await
            .unwrap_err()
            .code(),
        Some(ErrorCode::NotJoined)
    );
    assert_eq!(
        guest
            .request("publisher.offer", json!({"sdp":"forged","tracks":[]}))
            .await
            .unwrap_err()
            .code(),
        Some(ErrorCode::NotJoined)
    );
    let pending = host
        .request("meeting.action", json!({"action":{"type":"lobby.list"}}))
        .await
        .unwrap();
    let id = &pending["waiting"][0]["id"];
    host.request(
        "meeting.action",
        json!({"action":{"type":"lobby.admit","id":id}}),
    )
    .await
    .unwrap();
    let admitted = guest
        .wait_event("lobby.admitted", Duration::from_secs(3))
        .await
        .unwrap();
    assert!(admitted["data"]["participant"]["participant_id"].is_string());
    assert!(guest.request("meeting.snapshot", json!({})).await.is_ok());
}

#[tokio::test]
async fn locked_room_rejects_new_guests_but_allows_existing_session_resume() {
    let server = common::start("").await;
    let mut host = server.signal().await;
    host.request(
        "join",
        json!({"token":server.token("locked","host",Role::Host)}),
    )
    .await
    .unwrap();
    let mut member = server.signal().await;
    let joined = member
        .request(
            "join",
            json!({"token":server.token("locked","member",Role::Participant)}),
        )
        .await
        .unwrap();
    assert_eq!(
        member
            .request(
                "meeting.action",
                json!({"action":{"type":"room.lock","locked":true}})
            )
            .await
            .unwrap_err()
            .code(),
        Some(ErrorCode::Forbidden)
    );
    host.request(
        "meeting.action",
        json!({"action":{"type":"room.lock","locked":true}}),
    )
    .await
    .unwrap();
    let mut stranger = server.signal().await;
    assert_eq!(
        stranger
            .request(
                "join",
                json!({"token":server.token("locked","stranger",Role::Participant)})
            )
            .await
            .unwrap_err()
            .code(),
        Some(ErrorCode::Forbidden)
    );
    member.drop_connection().await;
    let mut resumed = server.signal().await;
    let join=resumed.request("join",json!({"token":server.token("locked","member",Role::Participant),"resume_session_id":joined["session_id"]})).await.unwrap();
    assert_eq!(join["resumed"], true);
}

#[tokio::test]
async fn host_mute_stops_legacy_sender_until_it_explicitly_unmutes() {
    use ecochain_rtc_server::bot::Bot;
    let server = common::start("").await;
    let mut host = server.signal().await;
    host.request(
        "join",
        json!({"token":server.token("muting","host",Role::Host)}),
    )
    .await
    .unwrap();
    let mut source = server.bot("muting", "source");
    source.video_kbps = None;
    let publisher = Bot::start(source).await.unwrap();
    let mut sink = server.bot("muting", "sink");
    sink.audio = false;
    sink.video_kbps = None;
    let receiver = Bot::start(sink).await.unwrap();
    assert!(
        receiver
            .wait_for(Duration::from_secs(5), |s| s.audio_frames > 10)
            .await
    );
    let id = publisher.stats().participant_id.unwrap();
    host.request(
        "meeting.action",
        json!({"action":{"type":"participant.mute","participant_id":id}}),
    )
    .await
    .unwrap();
    tokio::time::sleep(Duration::from_millis(150)).await;
    let stopped = receiver.stats().audio_frames;
    tokio::time::sleep(Duration::from_millis(250)).await;
    assert_eq!(receiver.stats().audio_frames, stopped);
    publisher.set_audio_muted(false);
    assert!(
        receiver
            .wait_for(Duration::from_secs(3), |s| s.audio_frames > stopped + 5)
            .await
    );
    publisher.leave().await;
    receiver.leave().await;
}

#[tokio::test]
async fn presentation_handoff_is_an_offer_until_the_invitee_starts_capture() {
    let server = common::start("").await;
    let mut host = server.signal().await;
    let h = host
        .request(
            "join",
            json!({"token":server.token("handoff","host",Role::Host)}),
        )
        .await
        .unwrap();
    let mut guest = server.signal().await;
    let g = guest
        .request(
            "join",
            json!({"token":server.token("handoff","guest",Role::Participant)}),
        )
        .await
        .unwrap();
    host.request("meeting.action", json!({"action":{"type":"board.open"}}))
        .await
        .unwrap();
    assert_eq!(
        guest
            .request(
                "meeting.action",
                json!({"action":{"type":"presentation.begin"}})
            )
            .await
            .unwrap_err()
            .code(),
        Some(ErrorCode::Forbidden)
    );
    host.request("meeting.action",json!({"action":{"type":"presentation.offer","participant_id":g["participant"]["participant_id"]}})).await.unwrap();
    assert_eq!(
        guest.request("meeting.snapshot", json!({})).await.unwrap()["presentation"]["presenter_id"],
        h["participant"]["participant_id"]
    );
    guest
        .request(
            "meeting.action",
            json!({"action":{"type":"presentation.begin"}}),
        )
        .await
        .unwrap();
    let state = host.request("meeting.snapshot", json!({})).await.unwrap();
    assert_eq!(
        state["presentation"]["presenter_id"],
        g["participant"]["participant_id"]
    );
    assert!(state["presentation_offer"].is_null());
}

#[tokio::test]
async fn host_sharing_policy_requires_a_host_offer_and_can_close_an_invited_stage() {
    let server = common::start("").await;
    let mut host = server.signal().await;
    let h = host
        .request(
            "join",
            json!({"token":server.token("policy","host",Role::Host)}),
        )
        .await
        .unwrap();
    let mut guest = server.signal().await;
    let g = guest
        .request(
            "join",
            json!({"token":server.token("policy","guest",Role::Participant)}),
        )
        .await
        .unwrap();
    let action = json!({"action":{"type":"presentation.policy","mode":"host_or_invited"}});
    assert_eq!(
        guest
            .request("meeting.action", action.clone())
            .await
            .unwrap_err()
            .code(),
        Some(ErrorCode::Forbidden)
    );
    guest
        .request(
            "meeting.action",
            json!({"action":{"type":"presentation.begin"}}),
        )
        .await
        .unwrap();
    host.request("meeting.action", action).await.unwrap();
    assert!(
        host.request("meeting.snapshot", json!({})).await.unwrap()["presentation"].is_null(),
        "revocation must clear the public stage and stop the SDK capture"
    );
    for kind in ["presentation.begin", "board.open"] {
        assert_eq!(
            guest
                .request("meeting.action", json!({"action":{"type":kind}}))
                .await
                .unwrap_err()
                .code(),
            Some(ErrorCode::Forbidden)
        );
    }
    host.request("meeting.action",json!({"action":{"type":"presentation.offer","participant_id":g["participant"]["participant_id"]}})).await.unwrap();
    guest
        .request(
            "meeting.action",
            json!({"action":{"type":"presentation.begin"}}),
        )
        .await
        .unwrap();
    let state = guest.request("meeting.snapshot", json!({})).await.unwrap();
    assert_eq!(state["presentation"]["invited"], true);
    host.request(
        "meeting.action",
        json!({"action":{"type":"presentation.end"}}),
    )
    .await
    .unwrap();
    assert_eq!(
        guest
            .request(
                "meeting.action",
                json!({"action":{"type":"presentation.begin"}})
            )
            .await
            .unwrap_err()
            .code(),
        Some(ErrorCode::Forbidden)
    );
    host.request("meeting.action", json!({"action":{"type":"board.open"}}))
        .await
        .unwrap();
    let state = host.request("meeting.snapshot", json!({})).await.unwrap();
    assert_eq!(
        state["presentation"]["presenter_id"],
        h["participant"]["participant_id"]
    );
}

#[tokio::test]
async fn empty_room_stays_open_only_while_a_guest_waits() {
    let server = common::start("").await;
    let mut host = server.signal().await;
    host.request(
        "join",
        json!({"token":server.token("lobby-empty","host",Role::Host)}),
    )
    .await
    .unwrap();
    host.request(
        "meeting.action",
        json!({"action":{"type":"lobby.configure","enabled":true}}),
    )
    .await
    .unwrap();
    let mut guest = server.signal().await;
    let waiting = guest
        .request(
            "join",
            json!({"token":server.token("lobby-empty","guest",Role::Participant)}),
        )
        .await
        .unwrap();
    assert_eq!(waiting["waiting"], true);

    // The host leaves without ending the meeting; empty_room_ttl_secs is 1.
    host.request("leave", json!({})).await.unwrap();
    tokio::time::sleep(Duration::from_millis(2500)).await;
    assert_eq!(server.metric("ecochain_rtc_rooms_active"), 1);

    // The returning host finds the guest and can let them in.
    let mut host = server.signal().await;
    let joined = host
        .request(
            "join",
            json!({"token":server.token("lobby-empty","host",Role::Host)}),
        )
        .await
        .unwrap();
    let id = &joined["lobby"]["waiting"][0]["id"];
    assert_eq!(*id, waiting["waiting_id"]);
    host.request(
        "meeting.action",
        json!({"action":{"type":"lobby.admit","id":id}}),
    )
    .await
    .unwrap();
    guest
        .wait_event("lobby.admitted", Duration::from_secs(3))
        .await
        .unwrap();

    // Another guest waits in the empty room, then gives up: nothing remains.
    let mut late = server.signal().await;
    late.request(
        "join",
        json!({"token":server.token("lobby-empty","late",Role::Participant)}),
    )
    .await
    .unwrap();
    guest.request("leave", json!({})).await.unwrap();
    host.request("leave", json!({})).await.unwrap();
    tokio::time::sleep(Duration::from_millis(2500)).await;
    assert_eq!(server.metric("ecochain_rtc_rooms_active"), 1);
    late.drop_connection().await;
    tokio::time::sleep(Duration::from_millis(2500)).await;
    assert_eq!(server.metric("ecochain_rtc_rooms_active"), 0);
    assert_eq!(server.metric("ecochain_rtc_connections_active"), 0);
}

/// The `(participant name, status)` pairs of a snapshot or event.
fn local_recordings(data: &serde_json::Value) -> Vec<(String, String)> {
    let text = |v: &serde_json::Value| v.as_str().unwrap().to_owned();
    data["entries"]
        .as_array()
        .unwrap()
        .iter()
        .map(|e| (text(&e["name"]).to_lowercase(), text(&e["status"])))
        .collect()
}

#[tokio::test]
async fn local_recording_needs_a_host_and_is_shown_to_everybody() {
    let server = common::start("").await;
    let mut clients = Vec::new();
    let mut ids = Vec::new();
    for (name, role) in [
        ("host", Role::Host),
        ("ali", Role::Participant),
        ("guest", Role::Participant),
    ] {
        let mut client = server.signal().await;
        let joined = client
            .request("join", json!({"token":server.token("rec", name, role)}))
            .await
            .unwrap();
        assert!(joined["capabilities"]
            .as_array()
            .unwrap()
            .contains(&json!("local_recording_v1")));
        ids.push(joined["participant"]["participant_id"].clone());
        clients.push(client);
    }
    let mut guest = clients.pop().unwrap();
    let mut ali = clients.pop().unwrap();
    let mut host = clients.pop().unwrap();
    let action = |kind: &str| json!({"action":{"type":format!("local_recording.{kind}")}});
    let respond = |allow: bool| json!({"action":{"type":"local_recording.respond","participant_id":ids[1],"allow":allow}});
    let wait = Duration::from_secs(3);
    let one = |status: &str| vec![("ali".to_owned(), status.to_owned())];

    // Without permission: refused, and nobody can grant it to themselves.
    for request in [action("start"), respond(true)] {
        let error = ali.request("meeting.action", request).await.unwrap_err();
        assert_eq!(error.code(), Some(ErrorCode::Forbidden));
    }
    ali.request("meeting.action", action("request"))
        .await
        .unwrap();
    let seen = host
        .wait_event("local_recording.changed", wait)
        .await
        .unwrap();
    assert_eq!(local_recordings(&seen["data"]), one("requested"));
    let seen = guest
        .wait_event("local_recording.changed", wait)
        .await
        .unwrap();
    assert_eq!(local_recordings(&seen["data"]), [], "a request is private");
    let error = ali
        .request("meeting.action", action("start"))
        .await
        .unwrap_err();
    assert_eq!(error.code(), Some(ErrorCode::Forbidden));

    // Allowed: everybody sees the recording, latecomers too.
    host.request("meeting.action", respond(true)).await.unwrap();
    guest
        .wait_event("local_recording.changed", wait)
        .await
        .unwrap();
    ali.request("meeting.action", action("start"))
        .await
        .unwrap();
    let seen = guest
        .wait_event("local_recording.changed", wait)
        .await
        .unwrap();
    assert_eq!(local_recordings(&seen["data"]), one("recording"));
    let mut late = server.signal().await;
    let joined = late
        .request(
            "join",
            json!({"token":server.token("rec", "late", Role::Participant)}),
        )
        .await
        .unwrap();
    assert_eq!(
        local_recordings(&joined["local_recordings"]),
        one("recording")
    );

    // The permission survives a stop, but not the host's "no".
    let own = ali.request("meeting.action", action("stop")).await.unwrap();
    assert_eq!(local_recordings(&own), one("allowed"));
    ali.request("meeting.action", action("start"))
        .await
        .unwrap();
    let left = host
        .request("meeting.action", respond(false))
        .await
        .unwrap();
    assert_eq!(local_recordings(&left), []);
    let error = ali
        .request("meeting.action", action("start"))
        .await
        .unwrap_err();
    assert_eq!(error.code(), Some(ErrorCode::Forbidden));

    // A host starts at once; leaving clears it for the others.
    let own = host
        .request("meeting.action", action("start"))
        .await
        .unwrap();
    assert_eq!(
        local_recordings(&own),
        [("host".to_owned(), "recording".to_owned())]
    );
    host.request("leave", json!({})).await.unwrap();
    let deadline = std::time::Instant::now() + wait;
    loop {
        let seen = late
            .wait_event("local_recording.changed", wait)
            .await
            .unwrap();
        if local_recordings(&seen["data"]).is_empty() {
            // Skips the two older changes: ali's stop and the refusal.
            if late
                .wait_event("local_recording.changed", Duration::from_millis(300))
                .await
                .is_err()
            {
                break;
            }
        }
        assert!(std::time::Instant::now() < deadline);
    }
}
