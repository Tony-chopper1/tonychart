pub mod auth;
pub mod config;
pub mod db;
pub mod devices;
pub mod error;
pub mod media;
pub mod messages;
pub mod pairing;
pub mod scheduled;
pub mod shares;
pub mod state;
pub mod ws;

use axum::{
    extract::DefaultBodyLimit,
    routing::{delete, get, patch, post},
    Json, Router,
};
use serde_json::json;
use tower_http::{cors::CorsLayer, trace::TraceLayer};

use crate::state::AppState;

async fn health() -> Json<serde_json::Value> {
    Json(json!({
        "status": "ok",
        "service": "tonychart-server",
        "version": env!("CARGO_PKG_VERSION"),
    }))
}

pub fn build_app(state: AppState) -> Router {
    Router::new()
        .route("/api/health", get(health))
        .route("/api/auth/register", post(auth::register))
        .route("/api/auth/login", post(auth::login))
        .route("/api/auth/firebase", post(auth::firebase_exchange))
        .route("/api/auth/me", get(auth::me))
        .route("/api/auth/profile", patch(auth::update_profile))
        .route("/api/pairing/create", post(pairing::create_pairing))
        .route("/api/pairing/poll/{id}", get(pairing::poll_pairing))
        .route("/api/pairing/approve", post(pairing::approve_pairing))
        .route("/api/devices", get(devices::list_devices))
        .route("/api/devices/{id}", delete(devices::delete_device))
        .route(
            "/api/messages/{chat_id}",
            get(messages::list_messages).post(messages::send_message),
        )
        .route("/api/messages/schedule", post(scheduled::schedule_message))
        .route("/api/messages/scheduled", get(scheduled::list_scheduled))
        .route("/api/messages/scheduled/{id}", delete(scheduled::cancel_scheduled))
        .route("/api/shares", post(shares::create_share))
        .route("/api/shares/{token}", get(shares::get_share).delete(shares::revoke_share))
        .route("/api/chats/{chat_id}/shares", get(shares::list_chat_shares))
        .route("/api/media", post(media::upload_media))
        .route("/api/media/{blob_id}", get(media::download_media).delete(media::delete_media))
        .route("/api/gifs/search", get(media::search_gifs))
        .route("/api/stickers/packs", get(media::list_sticker_packs))
        .route("/api/ws", get(ws::ws_handler))
        .layer(DefaultBodyLimit::max(12 * 1024 * 1024))
        .layer(CorsLayer::permissive())
        .layer(TraceLayer::new_for_http())
        .with_state(state)
}
