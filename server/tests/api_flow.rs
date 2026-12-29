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
