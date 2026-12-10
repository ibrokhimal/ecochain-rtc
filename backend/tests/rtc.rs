//! The backend together with the real RTC server.

mod common;

use common::*;
use ecochain_rtc_server::{bot::SignalClient, config, protocol::ErrorCode};
use serde_json::{json, Value};
use sqlx::PgPool;
use std::time::Duration;

async fn start_both(db: PgPool) -> (Backend, ecochain_rtc_server::Server) {
    let text = format!(
        r#"
mode = "development"
[http]
bind = "127.0.0.1:0"
[auth]
issuer = "ecochain-test"
token_secret = "{RTC_SECRET}"
admin_key = "{RTC_ADMIN}"
[rooms]
auto_create = false
[media]
udp_port = 0
listen = [{{ bind_ip = "127.0.0.1" }}]
"#
    );
    let config = config::parse(&text, std::path::Path::new("."), &|_| None).unwrap();
    let rtc = ecochain_rtc_server::start(config).await.unwrap();
    let url = format!("http://{}", rtc.http_addr);
    (start_with(db, "", "", Some(url)).await, rtc)
}

async fn connect(joined: &Value) -> SignalClient {
    SignalClient::connect(joined["rtc"]["url"].as_str().unwrap())
        .await
        .unwrap()
}

#[sqlx::test]
async fn lobby_then_end(db: PgPool) {
    let (b, _rtc) = start_both(db).await;
    let (_, code) = b.meeting(json!({"lobby_enabled": true})).await;

    // The guest is first and waits.
    let guest = b.join(&code, None).await.ok();
    let mut guest_ws = connect(&guest).await;
    let token = json!({"token": guest["rtc"]["token"]});
    assert_eq!(
        guest_ws.request("join", token).await.unwrap()["waiting"],
        true
    );

    // The owner comes as the host and lets them in.
    let owner = b.join(&code, Some(&b.login("owner"))).await.ok();
    let mut owner_ws = connect(&owner).await;
    let token = json!({"token": owner["rtc"]["token"]});
    assert_eq!(
        owner_ws.request("join", token).await.unwrap()["meeting"]["lobby_enabled"],
        true
    );
    let action = |action: Value| json!({"action": action});
    let list = owner_ws
        .request("meeting.action", action(json!({"type": "lobby.list"})))
        .await
        .unwrap();
    assert_eq!(list["waiting"][0]["name"], "Aziz");
    let admit = json!({"type": "lobby.admit", "id": list["waiting"][0]["id"]});
    owner_ws
        .request("meeting.action", action(admit))
        .await
        .unwrap();
    guest_ws
        .wait_event("lobby.admitted", Duration::from_secs(5))
        .await
        .unwrap();

    let fresh = b.refresh(&guest, None).await.ok();
    assert_eq!(
        rtc_claims(&fresh["token"])["sub"],
        guest["participant"]["identity"]
    );

    owner_ws.request("room.end", json!({})).await.unwrap();
    guest_ws
        .wait_event("room.ended", Duration::from_secs(5))
        .await
        .unwrap();
    b.join(&code, None).await.fails(410, "meeting_ended");
    b.refresh(&guest, None).await.fails(410, "meeting_ended");

    // An old token does not bring it back either.
    let mut late = connect(&guest).await;
    let error = late
        .request("join", json!({"token": fresh["token"]}))
        .await
        .unwrap_err();
    assert_eq!(error.code(), Some(ErrorCode::RoomEnded));
}
