use axum::{
    body::Body,
    http::{header, Request, StatusCode},
};
use http_body_util::BodyExt;
use serde_json::{json, Value};
use tonychart_server::{build_app, db, state::AppState};
use tower::ServiceExt;

async fn test_app() -> axum::Router {
    let pool = db::connect_and_migrate("sqlite::memory:")
        .await
        .expect("in-memory sqlite failed");
    let state = AppState::new(pool, "test-jwt-secret-12345".to_string());
    build_app(state)
}

async fn json_body(res: axum::response::Response) -> Value {
    let bytes = res.into_body().collect().await.unwrap().to_bytes();
    serde_json::from_slice(&bytes).unwrap()
}

#[tokio::test]
async fn health_check_returns_ok() {
    let app = test_app().await;
    let res = app
        .oneshot(
            Request::builder()
                .uri("/api/health")
                .body(Body::empty())
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(res.status(), StatusCode::OK);
    let body = json_body(res).await;
    assert_eq!(body["status"], "ok");
    assert_eq!(body["service"], "tonychart-server");
}

#[tokio::test]
async fn auth_profile_and_qr_pairing_end_to_end() {
    let app = test_app().await;

    // 1. Unauthorized /api/auth/me returns 401
    let res = app
        .clone()
        .oneshot(
            Request::builder()
                .uri("/api/auth/me")
                .body(Body::empty())
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(res.status(), StatusCode::UNAUTHORIZED);

    // 2. Register user on mobile device
    let res = app
        .clone()
        .oneshot(
            Request::builder()
                .method("POST")
                .uri("/api/auth/register")
                .header(header::CONTENT_TYPE, "application/json")
                .body(Body::from(
                    json!({
                        "username": "maya_dev",
                        "password": "supersecretpassword",
                        "display_name": "Maya Lin",
                        "device_name": "Pixel 9 Pro",
                        "platform": "Android"
                    })
                    .to_string(),
                ))
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(res.status(), StatusCode::OK);
    let reg = json_body(res).await;
    let mobile_token = reg["token"].as_str().unwrap().to_string();
    assert_eq!(reg["user"]["username"], "@maya_dev");
    assert_eq!(
        reg["recovery_phrase"]
            .as_str()
            .unwrap()
            .split_whitespace()
            .count(),
        12
    );

    // 3. Duplicate registration returns 409 Conflict
    let res = app
        .clone()
        .oneshot(
            Request::builder()
                .method("POST")
                .uri("/api/auth/register")
                .header(header::CONTENT_TYPE, "application/json")
                .body(Body::from(
                    json!({
                        "username": "@maya_dev",
                        "password": "supersecretpassword"
                    })
                    .to_string(),
                ))
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(res.status(), StatusCode::CONFLICT);

    // 4. Desktop creates QR pairing session
    let res = app
        .clone()
        .oneshot(
            Request::builder()
                .method("POST")
                .uri("/api/pairing/create")
                .header(header::CONTENT_TYPE, "application/json")
                .body(Body::from(
                    json!({
                        "device_name": "Ubuntu Desktop",
                        "platform": "Linux Desktop"
                    })
                    .to_string(),
                ))
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(res.status(), StatusCode::OK);
    let pair = json_body(res).await;
    let pairing_id = pair["pairing_id"].as_str().unwrap().to_string();
    assert!(pair["qr_payload"].as_str().unwrap().starts_with("tonychart://link?"));

    // 5. Poll returns pending before approval
    let res = app
        .clone()
        .oneshot(
            Request::builder()
                .uri(format!("/api/pairing/poll/{pairing_id}"))
                .body(Body::empty())
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(json_body(res).await["status"], "pending");

    // 6. Authenticated mobile approves pairing
    let res = app
        .clone()
        .oneshot(
            Request::builder()
                .method("POST")
                .uri("/api/pairing/approve")
                .header(header::CONTENT_TYPE, "application/json")
                .header(header::AUTHORIZATION, format!("Bearer {mobile_token}"))
                .body(Body::from(json!({ "pairing_id": pairing_id }).to_string()))
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(res.status(), StatusCode::OK);
    let approved = json_body(res).await;
    let desktop_device_id = approved["device"]["id"].as_str().unwrap().to_string();

    // 7. Desktop poll now receives approved + JWT
    let res = app
        .clone()
        .oneshot(
            Request::builder()
                .uri(format!("/api/pairing/poll/{pairing_id}"))
                .body(Body::empty())
                .unwrap(),
        )
        .await
        .unwrap();
    let polled = json_body(res).await;
    assert_eq!(polled["status"], "approved");
    assert!(polled["token"].as_str().is_some());

    // 8. Linked devices list shows both mobile + desktop
    let res = app
        .clone()
        .oneshot(
            Request::builder()
                .uri("/api/devices")
                .header(header::AUTHORIZATION, format!("Bearer {mobile_token}"))
                .body(Body::empty())
                .unwrap(),
        )
        .await
        .unwrap();
    let devices = json_body(res).await;
    assert_eq!(devices["devices"].as_array().unwrap().len(), 2);

    // 9. Update profile bio
    let res = app
        .clone()
        .oneshot(
            Request::builder()
                .method("PATCH")
                .uri("/api/auth/profile")
                .header(header::CONTENT_TYPE, "application/json")
                .header(header::AUTHORIZATION, format!("Bearer {mobile_token}"))
                .body(Body::from(json!({ "bio": "Rust E2EE dev" }).to_string()))
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(json_body(res).await["bio"], "Rust E2EE dev");

    // 10. Unlink desktop device
    let res = app
        .oneshot(
            Request::builder()
                .method("DELETE")
                .uri(format!("/api/devices/{desktop_device_id}"))
                .header(header::AUTHORIZATION, format!("Bearer {mobile_token}"))
                .body(Body::empty())
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(res.status(), StatusCode::OK);
}

#[tokio::test]
async fn shares_encrypted_snapshots_and_media_proxy_flow() {
    let app = test_app().await;

    // Register user
    let res = app
        .clone()
        .oneshot(
            Request::builder()
                .method("POST")
                .uri("/api/auth/register")
                .header(header::CONTENT_TYPE, "application/json")
                .body(Body::from(
                    json!({
                        "username": "alice_p4",
                        "password": "strongpassword123"
                    })
                    .to_string(),
                ))
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(res.status(), StatusCode::OK);
    let token = json_body(res).await["token"].as_str().unwrap().to_string();

    // 1. Create encrypted snapshot share (server only sees ciphertext, never #key=)
    let res = app
        .clone()
        .oneshot(
            Request::builder()
                .method("POST")
                .uri("/api/shares")
                .header(header::CONTENT_TYPE, "application/json")
                .header(header::AUTHORIZATION, format!("Bearer {token}"))
                .body(Body::from(
                    json!({
                        "chat_id": "c_maya",
                        "mode": "read_only_snapshot",
                        "ttl_seconds": 3600,
                        "max_uses": 1,
                        "ciphertext": "opaque_nonce_ct_tag_blob"
                    })
                    .to_string(),
                ))
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(res.status(), StatusCode::OK);
    let share_token = json_body(res).await["token"].as_str().unwrap().to_string();

    // 2. First public GET returns opaque ciphertext and consumes the 1 use
    let res = app
        .clone()
        .oneshot(
            Request::builder()
                .uri(format!("/api/shares/{share_token}"))
                .body(Body::empty())
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(res.status(), StatusCode::OK);
    let fetched = json_body(res).await;
    assert_eq!(fetched["ciphertext"], "opaque_nonce_ct_tag_blob");
    assert_eq!(fetched["uses_count"], 1);

    // 3. Second GET returns 410 Gone (max_uses exhausted)
    let res = app
        .clone()
        .oneshot(
            Request::builder()
                .uri(format!("/api/shares/{share_token}"))
                .body(Body::empty())
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(res.status(), StatusCode::GONE);

    // 4. Create live invite, list it, revoke it, verify 410 Gone
    let res = app
        .clone()
        .oneshot(
            Request::builder()
                .method("POST")
                .uri("/api/shares")
                .header(header::CONTENT_TYPE, "application/json")
                .header(header::AUTHORIZATION, format!("Bearer {token}"))
                .body(Body::from(
                    json!({
                        "chat_id": "c_maya",
                        "mode": "live_invite",
                        "ttl_seconds": 600,
                        "max_uses": 5
                    })
                    .to_string(),
                ))
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(res.status(), StatusCode::OK);
    let invite_body = json_body(res).await;
    let invite_token = invite_body["token"].as_str().unwrap().to_string();
    let invite_short_code = invite_body["short_code"].as_str().unwrap().to_string();
    assert!(invite_short_code.starts_with("TMP-"));

    // 4b. Lookup by short code (case-insensitive) succeeds
    let res = app
        .clone()
        .oneshot(
            Request::builder()
                .uri(format!("/api/shares/{}", invite_short_code.to_lowercase()))
                .body(Body::empty())
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(res.status(), StatusCode::OK);
    assert_eq!(json_body(res).await["token"], invite_token);

    let res = app
        .clone()
        .oneshot(
            Request::builder()
                .uri("/api/chats/c_maya/shares")
                .header(header::AUTHORIZATION, format!("Bearer {token}"))
                .body(Body::empty())
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(json_body(res).await["shares"].as_array().unwrap().len(), 2);

    let res = app
        .clone()
        .oneshot(
            Request::builder()
                .method("DELETE")
                .uri(format!("/api/shares/{invite_token}"))
                .header(header::AUTHORIZATION, format!("Bearer {token}"))
                .body(Body::empty())
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(res.status(), StatusCode::OK);

    let res = app
        .clone()
        .oneshot(
            Request::builder()
                .uri(format!("/api/shares/{invite_token}"))
                .body(Body::empty())
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(res.status(), StatusCode::GONE);

    // 5. Encrypted media blob upload, download & delete
    let res = app
        .clone()
        .oneshot(
            Request::builder()
                .method("POST")
                .uri("/api/media")
                .header(header::CONTENT_TYPE, "application/json")
                .header(header::AUTHORIZATION, format!("Bearer {token}"))
                .body(Body::from(
                    json!({
                        "content_type": "image/webp",
                        "ciphertext_b64": "ZW5jcnlwdGVkX2J5dGVzX3Yx"
                    })
                    .to_string(),
                ))
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(res.status(), StatusCode::OK);
    let blob_id = json_body(res).await["blob_id"].as_str().unwrap().to_string();

    let res = app
        .clone()
        .oneshot(
            Request::builder()
                .uri(format!("/api/media/{blob_id}"))
                .header(header::AUTHORIZATION, format!("Bearer {token}"))
                .body(Body::empty())
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(res.status(), StatusCode::OK);
    assert_eq!(
        json_body(res).await["ciphertext_b64"],
        "ZW5jcnlwdGVkX2J5dGVzX3Yx"
    );

    let res = app
        .clone()
        .oneshot(
            Request::builder()
                .method("DELETE")
                .uri(format!("/api/media/{blob_id}"))
                .header(header::AUTHORIZATION, format!("Bearer {token}"))
                .body(Body::empty())
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(res.status(), StatusCode::OK);

    // 6. Privacy-proxied GIF search & sticker packs manifest
    let res = app
        .clone()
        .oneshot(
            Request::builder()
                .uri("/api/gifs/search?q=coffee")
                .body(Body::empty())
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(res.status(), StatusCode::OK);
    let gifs = json_body(res).await;
    assert_eq!(gifs["privacy_proxied"], true);
    assert_eq!(gifs["results"].as_array().unwrap().len(), 1);
    assert_eq!(gifs["results"][0]["tag"], "coffee time");

    let res = app
        .oneshot(
            Request::builder()
                .uri("/api/stickers/packs")
                .body(Body::empty())
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(res.status(), StatusCode::OK);
    assert!(json_body(res).await["packs"].as_array().unwrap().len() >= 2);
}

#[tokio::test]
async fn scheduled_and_silent_delivery_engine_promotes_due_messages() {
    let pool = db::connect_and_migrate("sqlite::memory:")
        .await
        .expect("in-memory sqlite failed");
    let state = AppState::new(pool, "test-jwt-secret-sched".to_string());
    let app = build_app(state.clone());

    // Register user
    let res = app
        .clone()
        .oneshot(
            Request::builder()
                .method("POST")
                .uri("/api/auth/register")
                .header(header::CONTENT_TYPE, "application/json")
                .body(Body::from(
                    json!({
                        "username": "sched_dev",
                        "password": "strongpassword123"
                    })
                    .to_string(),
                ))
                .unwrap(),
        )
        .await
        .unwrap();
    let token = json_body(res).await["token"].as_str().unwrap().to_string();

    // Queue a due silent message (timestamp in the past)
    let past = (chrono::Utc::now() - chrono::Duration::seconds(5)).to_rfc3339();
    let res = app
        .clone()
        .oneshot(
            Request::builder()
                .method("POST")
                .uri("/api/messages/schedule")
                .header(header::CONTENT_TYPE, "application/json")
                .header(header::AUTHORIZATION, format!("Bearer {token}"))
                .body(Body::from(
                    json!({
                        "chat_id": "c_core",
                        "ciphertext": "silent_sched_payload",
                        "deliver_at": past,
                        "is_silent": true
                    })
                    .to_string(),
                ))
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(res.status(), StatusCode::OK);

    // Queue a future message and cancel it
    let future = (chrono::Utc::now() + chrono::Duration::hours(2)).to_rfc3339();
    let res = app
        .clone()
        .oneshot(
            Request::builder()
                .method("POST")
                .uri("/api/messages/schedule")
                .header(header::CONTENT_TYPE, "application/json")
                .header(header::AUTHORIZATION, format!("Bearer {token}"))
                .body(Body::from(
                    json!({
                        "chat_id": "c_core",
                        "ciphertext": "cancel_me",
                        "deliver_at": future
                    })
                    .to_string(),
                ))
                .unwrap(),
        )
        .await
        .unwrap();
    let cancel_id = json_body(res).await["id"].as_str().unwrap().to_string();

    // List shows 2 pending
    let res = app
        .clone()
        .oneshot(
            Request::builder()
                .uri("/api/messages/scheduled")
                .header(header::AUTHORIZATION, format!("Bearer {token}"))
                .body(Body::empty())
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(json_body(res).await["scheduled"].as_array().unwrap().len(), 2);

    // Cancel future one
    let res = app
        .clone()
        .oneshot(
            Request::builder()
                .method("DELETE")
                .uri(format!("/api/messages/scheduled/{cancel_id}"))
                .header(header::AUTHORIZATION, format!("Bearer {token}"))
                .body(Body::empty())
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(res.status(), StatusCode::OK);

    // Dispatcher promotes the due silent message into live chat messages
    let dispatched = tonychart_server::scheduled::dispatch_due_messages(&state)
        .await
        .unwrap();
    assert_eq!(dispatched, 1);

    let res = app
        .oneshot(
            Request::builder()
                .uri("/api/messages/c_core")
                .header(header::AUTHORIZATION, format!("Bearer {token}"))
                .body(Body::empty())
                .unwrap(),
        )
        .await
        .unwrap();
    let msgs = json_body(res).await;
    let list = msgs.as_array().unwrap();
    assert_eq!(list.len(), 1);
    assert_eq!(list[0]["ciphertext"], "silent_sched_payload");
    assert_eq!(list[0]["is_silent"], true);
}

#[tokio::test]
async fn firebase_exchange_and_two_way_text_and_image_messaging() {
    let pool = db::connect_and_migrate("sqlite::memory:")
        .await
        .expect("in-memory sqlite failed");
    let state = AppState::new(pool, "test-jwt-secret-dm".to_string());
    let mut rx = state.events.subscribe();
    let app = build_app(state);

    // 1. Desktop user registers with email
    let res = app
        .clone()
        .oneshot(
            Request::builder()
                .method("POST")
                .uri("/api/auth/register")
                .header(header::CONTENT_TYPE, "application/json")
                .body(Body::from(
                    json!({
                        "username": "desktop_user",
                        "email": "desktop@example.com",
                        "password": "strongpassword123",
                        "platform": "Linux Desktop"
                    })
                    .to_string(),
                ))
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(res.status(), StatusCode::OK);
    let desktop_token = json_body(res).await["token"].as_str().unwrap().to_string();

    // 2. Android Firebase user exchanges identity for a relay JWT
    let res = app
        .clone()
        .oneshot(
            Request::builder()
                .method("POST")
                .uri("/api/auth/firebase")
                .header(header::CONTENT_TYPE, "application/json")
                .body(Body::from(
                    json!({
                        "uid": "fb_uid_12345",
                        "email": "android@example.com",
                        "username": "android_user",
                        "display_name": "Android User",
                        "platform": "Android"
                    })
                    .to_string(),
                ))
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(res.status(), StatusCode::OK);
    let mobile_body = json_body(res).await;
    assert_eq!(mobile_body["user"]["username"], "@android_user");
    let mobile_token = mobile_body["token"].as_str().unwrap().to_string();

    // 3. Desktop sends text message to canonical DM room
    let room = "dm:android_user:desktop_user";
    let res = app
        .clone()
        .oneshot(
            Request::builder()
                .method("POST")
                .uri(format!("/api/messages/{room}"))
                .header(header::CONTENT_TYPE, "application/json")
                .header(header::AUTHORIZATION, format!("Bearer {desktop_token}"))
                .body(Body::from(
                    json!({
                        "ciphertext": "Hello from Linux!",
                        "kind": "text"
                    })
                    .to_string(),
                ))
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(res.status(), StatusCode::OK);
    let sent = json_body(res).await;
    assert_eq!(sent["sender_username"], "@desktop_user");
    assert!(!sent["sender_id"].as_str().unwrap().is_empty());

    // Confirm instant WS broadcast fired
    let ev = rx.try_recv().expect("expected WsEvent::Message broadcast");
    match ev {
        tonychart_server::state::WsEvent::Message { chat_id, ciphertext, .. } => {
            assert_eq!(chat_id, room);
            assert_eq!(ciphertext, "Hello from Linux!");
        }
        other => panic!("unexpected event: {other:?}"),
    }

    // 4. Mobile uploads encrypted image blob and sends image message
    let res = app
        .clone()
        .oneshot(
            Request::builder()
                .method("POST")
                .uri("/api/media")
                .header(header::CONTENT_TYPE, "application/json")
                .header(header::AUTHORIZATION, format!("Bearer {mobile_token}"))
                .body(Body::from(
                    json!({
                        "content_type": "image/png",
                        "ciphertext_b64": "aGVsbG8gaW1hZ2U="
                    })
                    .to_string(),
                ))
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(res.status(), StatusCode::OK);
    let blob_id = json_body(res).await["blob_id"].as_str().unwrap().to_string();

    let img_payload = json!({
        "v": 1,
        "name": "photo.png",
        "meta": "12 KB · Photo",
        "blob_id": blob_id,
        "caption": "Check this out"
    })
    .to_string();
    let res = app
        .clone()
        .oneshot(
            Request::builder()
                .method("POST")
                .uri(format!("/api/messages/{room}"))
                .header(header::CONTENT_TYPE, "application/json")
                .header(header::AUTHORIZATION, format!("Bearer {mobile_token}"))
                .body(Body::from(
                    json!({
                        "ciphertext": img_payload,
                        "kind": "image"
                    })
                    .to_string(),
                ))
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(res.status(), StatusCode::OK);

    // 5. Desktop fetches DM history and downloads Android's uploaded image blob
    let res = app
        .clone()
        .oneshot(
            Request::builder()
                .uri(format!("/api/messages/{room}"))
                .header(header::AUTHORIZATION, format!("Bearer {desktop_token}"))
                .body(Body::empty())
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(res.status(), StatusCode::OK);
    let history = json_body(res).await;
    let list = history.as_array().unwrap();
    assert_eq!(list.len(), 2);
    assert_eq!(list[1]["kind"], "image");

    let res = app
        .oneshot(
            Request::builder()
                .uri(format!("/api/media/{blob_id}"))
                .header(header::AUTHORIZATION, format!("Bearer {desktop_token}"))
                .body(Body::empty())
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(res.status(), StatusCode::OK);
    assert_eq!(json_body(res).await["ciphertext_b64"], "aGVsbG8gaW1hZ2U=");
}
