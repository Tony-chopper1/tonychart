use axum::{
    extract::{Path, State},
    Json,
};
use serde::Serialize;
use sqlx::Row;

use crate::{auth::AuthUser, error::AppError, state::AppState};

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
