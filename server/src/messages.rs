use axum::{
    extract::{Path, State},
    Json,
};
use chrono::Utc;
use serde::{Deserialize, Serialize};
use sqlx::Row;
use uuid::Uuid;

use crate::{
    auth::AuthUser,
    error::AppError,
    state::{AppState, WsEvent},
};

#[derive(Debug, Serialize)]
pub struct MessageEnvelope {
    pub id: String,
    pub chat_id: String,
    pub sender_id: String,
    pub sender_username: String,
    pub ciphertext: String,
    pub kind: String,
    pub is_silent: bool,
    pub created_at: String,
}

#[derive(Debug, Deserialize)]
pub struct SendMessageRequest {
    pub ciphertext: String,
    pub kind: Option<String>,
    #[serde(default)]
    pub is_silent: bool,
}

pub async fn list_messages(
    State(state): State<AppState>,
    _auth: AuthUser,
    Path(chat_id): Path<String>,
) -> Result<Json<Vec<MessageEnvelope>>, AppError> {
    let rows = sqlx::query(
        "SELECT id, chat_id, sender_id, sender_username, ciphertext, kind, is_silent, created_at
         FROM messages WHERE chat_id = ? ORDER BY created_at ASC LIMIT 200",
    )
    .bind(&chat_id)
    .fetch_all(&state.pool)
    .await?;

    let items = rows
        .into_iter()
        .map(|row| MessageEnvelope {
            id: row.get("id"),
            chat_id: row.get("chat_id"),
            sender_id: row.get("sender_id"),
            sender_username: row.get("sender_username"),
            ciphertext: row.get("ciphertext"),
            kind: row.get("kind"),
            is_silent: row.get::<i64, _>("is_silent") != 0,
            created_at: row.get("created_at"),
        })
        .collect();

    Ok(Json(items))
}

/// Persists a message in SQLite and immediately broadcasts `WsEvent::Message`
/// to all connected WebSocket clients so both sides see it instantly.
pub async fn send_message(
    State(state): State<AppState>,
    auth: AuthUser,
    Path(chat_id): Path<String>,
    Json(req): Json<SendMessageRequest>,
) -> Result<Json<MessageEnvelope>, AppError> {
    let clean_chat = chat_id.trim();
    if clean_chat.is_empty() {
        return Err(AppError::BadRequest("chat_id cannot be empty".into()));
    }
    let ciphertext = req.ciphertext.trim();
    if ciphertext.is_empty() {
        return Err(AppError::BadRequest("message cannot be empty".into()));
    }

    let id = Uuid::new_v4().to_string();
    let kind = req.kind.unwrap_or_else(|| "text".to_string());
    let created_at = Utc::now().to_rfc3339();

    sqlx::query(
        "INSERT INTO messages (id, chat_id, sender_id, sender_username, ciphertext, kind, is_silent, created_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?)",
    )
    .bind(&id)
    .bind(clean_chat)
    .bind(&auth.user_id)
    .bind(&auth.username)
    .bind(ciphertext)
    .bind(&kind)
    .bind(if req.is_silent { 1_i64 } else { 0_i64 })
    .bind(&created_at)
    .execute(&state.pool)
    .await?;

    let _ = state.events.send(WsEvent::Message {
        id: id.clone(),
        chat_id: clean_chat.to_string(),
        sender_id: auth.user_id.clone(),
        sender_username: auth.username.clone(),
        ciphertext: ciphertext.to_string(),
        kind: kind.clone(),
        is_silent: req.is_silent,
        created_at: created_at.clone(),
    });

    Ok(Json(MessageEnvelope {
        id,
        chat_id: clean_chat.to_string(),
        sender_id: auth.user_id,
        sender_username: auth.username,
        ciphertext: ciphertext.to_string(),
        kind,
        is_silent: req.is_silent,
        created_at,
    }))
}
