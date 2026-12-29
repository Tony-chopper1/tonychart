use std::{collections::HashMap, sync::Arc};

use chrono::{DateTime, Utc};
use serde::{Deserialize, Serialize};
use sqlx::SqlitePool;
use tokio::sync::{broadcast, RwLock};

#[derive(Clone, Debug, Serialize, Deserialize)]
pub struct UserPublic {
    pub id: String,
    pub username: String,
    pub display_name: String,
    pub bio: String,
}

#[derive(Clone, Debug, Serialize, Deserialize)]
pub struct DeviceRecord {
    pub id: String,
    pub name: String,
    pub platform: String,
    pub last_active: String,
}

#[derive(Clone, Debug)]
pub enum PairingStatus {
    Pending,
    Approved {
        token: String,
        user: UserPublic,
        device: DeviceRecord,
    },
}

#[derive(Clone, Debug)]
pub struct PairingSession {
    pub id: String,
    pub secret: String,
    pub device_name: String,
    pub platform: String,
    pub expires_at: DateTime<Utc>,
    pub status: PairingStatus,
}

#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(tag = "type", rename_all = "snake_case")]
pub enum WsEvent {
    Message {
        id: String,
        chat_id: String,
        sender_id: String,
        sender_username: String,
        ciphertext: String,
        kind: String,
        is_silent: bool,
        created_at: String,
    },
    Typing {
        chat_id: String,
        sender_username: String,
    },
    DevicePaired {
        pairing_id: String,
        device_name: String,
        platform: String,
    },
    Pong {
        timestamp: String,
    },
}

#[derive(Clone)]
pub struct AppState {
    pub pool: SqlitePool,
    pub jwt_secret: String,
    pub events: broadcast::Sender<WsEvent>,
    pub pairings: Arc<RwLock<HashMap<String, PairingSession>>>,
}

impl AppState {
    pub fn new(pool: SqlitePool, jwt_secret: String) -> Self {
        let (events, _) = broadcast::channel(256);
        Self {
            pool,
            jwt_secret,
            events,
            pairings: Arc::new(RwLock::new(HashMap::new())),
        }
    }
}
