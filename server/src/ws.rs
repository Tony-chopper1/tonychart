use axum::{
    extract::{
        ws::{Message, WebSocket, WebSocketUpgrade},
        Query, State,
    },
    response::Response,
};
use chrono::Utc;
use futures_util::{SinkExt, StreamExt};
use serde::Deserialize;
use uuid::Uuid;

use crate::{
    auth::{verify_jwt, AuthUser},
    error::AppError,
    state::{AppState, WsEvent},
};

#[derive(Debug, Deserialize)]
pub struct WsQuery {
    pub token: String,
}

#[derive(Debug, Deserialize)]
#[serde(tag = "type", rename_all = "snake_case")]
enum ClientCommand {
    SendMessage {
        chat_id: String,
        ciphertext: String,
        #[serde(default = "default_kind")]
        kind: String,
        #[serde(default)]
        is_silent: bool,
    },
    Typing {
        chat_id: String,
    },
    Ping,
}

fn default_kind() -> String {
    "text".to_string()
}

pub async fn ws_handler(
    ws: WebSocketUpgrade,
    State(state): State<AppState>,
    Query(query): Query<WsQuery>,
) -> Result<Response, AppError> {
    let auth = verify_jwt(&query.token, &state.jwt_secret)?;
    Ok(ws.on_upgrade(move |socket| handle_socket(socket, state, auth)))
}

async fn handle_socket(socket: WebSocket, state: AppState, auth: AuthUser) {
    let (mut sender, mut receiver) = socket.split();
    let mut rx = state.events.subscribe();

    let send_task = tokio::spawn(async move {
        while let Ok(event) = rx.recv().await {
            if let Ok(json) = serde_json::to_string(&event) {
                if sender.send(Message::Text(json.into())).await.is_err() {
                    break;
                }
            }
        }
    });

    while let Some(Ok(msg)) = receiver.next().await {
        let Message::Text(text) = msg else {
            continue;
        };

        let Ok(cmd) = serde_json::from_str::<ClientCommand>(&text) else {
            continue;
        };

        match cmd {
            ClientCommand::SendMessage {
                chat_id,
                ciphertext,
                kind,
                is_silent,
            } => {
                let id = Uuid::new_v4().to_string();
                let created_at = Utc::now().to_rfc3339();
                let _ = sqlx::query(
                    "INSERT INTO messages (id, chat_id, sender_id, sender_username, ciphertext, kind, is_silent, created_at)
                     VALUES (?, ?, ?, ?, ?, ?, ?, ?)",
                )
                .bind(&id)
                .bind(&chat_id)
                .bind(&auth.user_id)
                .bind(&auth.username)
                .bind(&ciphertext)
                .bind(&kind)
                .bind(if is_silent { 1 } else { 0 })
                .bind(&created_at)
                .execute(&state.pool)
                .await;

                let _ = state.events.send(WsEvent::Message {
                    id,
                    chat_id,
                    sender_id: auth.user_id.clone(),
                    sender_username: auth.username.clone(),
                    ciphertext,
                    kind,
                    is_silent,
                    created_at,
                });
            }
            ClientCommand::Typing { chat_id } => {
                let _ = state.events.send(WsEvent::Typing {
                    chat_id,
                    sender_username: auth.username.clone(),
                });
            }
            ClientCommand::Ping => {
                let _ = state.events.send(WsEvent::Pong {
                    timestamp: Utc::now().to_rfc3339(),
                });
            }
        }
    }

    send_task.abort();
}
