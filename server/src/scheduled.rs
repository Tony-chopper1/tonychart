use std::time::Duration as StdDuration;

use axum::{
    extract::{Path, State},
    Json,
};
use chrono::{DateTime, Utc};
use serde::{Deserialize, Serialize};
use sqlx::Row;
use uuid::Uuid;

use crate::{
    auth::AuthUser,
    error::AppError,
    state::{AppState, WsEvent},
};

#[derive(Debug, Deserialize)]
pub struct ScheduleMessageRequest {
    pub chat_id: String,
    pub ciphertext: String,
    pub deliver_at: String, // RFC3339 UTC timestamp
    pub kind: Option<String>,
    #[serde(default)]
    pub is_silent: bool,
}

#[derive(Debug, Serialize)]
pub struct ScheduledMessageRecord {
    pub id: String,
    pub chat_id: String,
    pub ciphertext: String,
    pub kind: String,
    pub is_silent: bool,
    pub deliver_at: String,
    pub delivered: bool,
    pub created_at: String,
}

#[derive(Debug, Serialize)]
pub struct ScheduledListResponse {
    pub scheduled: Vec<ScheduledMessageRecord>,
}

pub async fn schedule_message(
    State(state): State<AppState>,
    auth: AuthUser,
    Json(req): Json<ScheduleMessageRequest>,
) -> Result<Json<ScheduledMessageRecord>, AppError> {
    let chat_id = req.chat_id.trim();
    if chat_id.is_empty() {
        return Err(AppError::BadRequest("chat_id cannot be empty".into()));
    }
    let ciphertext = req.ciphertext.trim();
    if ciphertext.is_empty() {
        return Err(AppError::BadRequest("ciphertext cannot be empty".into()));
    }

    DateTime::parse_from_rfc3339(&req.deliver_at)
        .map_err(|_| AppError::BadRequest("deliver_at must be valid RFC3339".into()))?;

    let id = Uuid::new_v4().to_string();
    let kind = req.kind.unwrap_or_else(|| "text".to_string());
    let created_at = Utc::now().to_rfc3339();

    sqlx::query(
        "INSERT INTO scheduled_messages (id, chat_id, sender_id, sender_username, ciphertext, kind, is_silent, deliver_at, delivered, created_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, 0, ?)",
    )
    .bind(&id)
    .bind(chat_id)
    .bind(&auth.user_id)
    .bind(&auth.username)
    .bind(ciphertext)
    .bind(&kind)
    .bind(if req.is_silent { 1_i64 } else { 0_i64 })
    .bind(&req.deliver_at)
    .bind(&created_at)
    .execute(&state.pool)
    .await?;

    Ok(Json(ScheduledMessageRecord {
        id,
        chat_id: chat_id.to_string(),
        ciphertext: ciphertext.to_string(),
        kind,
        is_silent: req.is_silent,
        deliver_at: req.deliver_at,
        delivered: false,
        created_at,
    }))
}

pub async fn list_scheduled(
    State(state): State<AppState>,
    auth: AuthUser,
) -> Result<Json<ScheduledListResponse>, AppError> {
    let rows = sqlx::query(
        "SELECT id, chat_id, ciphertext, kind, is_silent, deliver_at, delivered, created_at
         FROM scheduled_messages
         WHERE sender_id = ? AND delivered = 0
         ORDER BY deliver_at ASC",
    )
    .bind(&auth.user_id)
    .fetch_all(&state.pool)
    .await?;

    let scheduled = rows
        .into_iter()
        .map(|row| ScheduledMessageRecord {
            id: row.get("id"),
            chat_id: row.get("chat_id"),
            ciphertext: row.get("ciphertext"),
            kind: row.get("kind"),
            is_silent: row.get::<i64, _>("is_silent") != 0,
            deliver_at: row.get("deliver_at"),
            delivered: row.get::<i64, _>("delivered") != 0,
            created_at: row.get("created_at"),
        })
        .collect();

    Ok(Json(ScheduledListResponse { scheduled }))
}

pub async fn cancel_scheduled(
    State(state): State<AppState>,
    auth: AuthUser,
    Path(id): Path<String>,
) -> Result<Json<serde_json::Value>, AppError> {
    let res = sqlx::query(
        "DELETE FROM scheduled_messages WHERE id = ? AND sender_id = ? AND delivered = 0",
    )
    .bind(&id)
    .bind(&auth.user_id)
    .execute(&state.pool)
    .await?;

    if res.rows_affected() == 0 {
        return Err(AppError::NotFound("scheduled message not found".into()));
    }

    Ok(Json(serde_json::json!({ "cancelled": true, "id": id })))
}

/// Promotes all due scheduled messages into `messages` and broadcasts WS events.
pub async fn dispatch_due_messages(state: &AppState) -> Result<usize, AppError> {
    let now = Utc::now();
    let rows = sqlx::query(
        "SELECT id, chat_id, sender_id, sender_username, ciphertext, kind, is_silent, deliver_at
         FROM scheduled_messages
         WHERE delivered = 0",
    )
    .fetch_all(&state.pool)
    .await?;

    let mut dispatched = 0usize;
    for row in rows {
        let deliver_at_str: String = row.get("deliver_at");
        let Ok(dt) = DateTime::parse_from_rfc3339(&deliver_at_str) else {
            continue;
        };
        if dt.with_timezone(&Utc) > now {
            continue;
        }

        let sched_id: String = row.get("id");
        let chat_id: String = row.get("chat_id");
        let sender_id: String = row.get("sender_id");
        let sender_username: String = row.get("sender_username");
        let ciphertext: String = row.get("ciphertext");
        let kind: String = row.get("kind");
        let is_silent = row.get::<i64, _>("is_silent") != 0;
        let msg_id = Uuid::new_v4().to_string();
        let created_at = now.to_rfc3339();

        let marked = sqlx::query(
            "UPDATE scheduled_messages SET delivered = 1 WHERE id = ? AND delivered = 0",
        )
        .bind(&sched_id)
        .execute(&state.pool)
        .await?;
        if marked.rows_affected() == 0 {
            continue;
        }

        sqlx::query(
            "INSERT INTO messages (id, chat_id, sender_id, sender_username, ciphertext, kind, is_silent, created_at)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?)",
        )
        .bind(&msg_id)
        .bind(&chat_id)
        .bind(&sender_id)
        .bind(&sender_username)
        .bind(&ciphertext)
        .bind(&kind)
        .bind(if is_silent { 1_i64 } else { 0_i64 })
        .bind(&created_at)
        .execute(&state.pool)
        .await?;

        let _ = state.events.send(WsEvent::Message {
            id: msg_id,
            chat_id,
            sender_id,
            sender_username,
            ciphertext,
            kind,
            is_silent,
            created_at,
        });
        dispatched += 1;
    }

    Ok(dispatched)
}

/// Spawns the background Tokio delivery worker polling due scheduled messages.
pub fn spawn_dispatcher(state: AppState) {
    tokio::spawn(async move {
        let mut interval = tokio::time::interval(StdDuration::from_secs(2));
        loop {
            interval.tick().await;
            if let Err(err) = dispatch_due_messages(&state).await {
                tracing::warn!("scheduled dispatcher error: {err}");
            }
        }
    });
}
