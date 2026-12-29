use axum::{
    extract::{Path, State},
    Json,
};
use chrono::{Duration, Utc};
use serde::{Deserialize, Serialize};
use sqlx::Row;
use uuid::Uuid;

use crate::{
    auth::{mint_jwt, AuthUser},
    error::AppError,
    state::{AppState, DeviceRecord, PairingSession, PairingStatus, UserPublic, WsEvent},
};

#[derive(Debug, Deserialize)]
pub struct CreatePairingRequest {
    pub device_name: Option<String>,
    pub platform: Option<String>,
}

#[derive(Debug, Serialize)]
pub struct CreatePairingResponse {
    pub pairing_id: String,
    pub qr_payload: String,
    pub expires_at: String,
    pub ttl_seconds: i64,
}

pub async fn create_pairing(
    State(state): State<AppState>,
    Json(req): Json<CreatePairingRequest>,
) -> Json<CreatePairingResponse> {
    let pairing_id = Uuid::new_v4().to_string();
    let secret = Uuid::new_v4().simple().to_string();
    let ttl_seconds = 60;
    let expires_at = Utc::now() + Duration::seconds(ttl_seconds);
    let device_name = req
        .device_name
        .filter(|s| !s.trim().is_empty())
        .unwrap_or_else(|| "TonyChart Desktop".to_string());
    let platform = req
        .platform
        .filter(|s| !s.trim().is_empty())
        .unwrap_or_else(|| "Linux Desktop".to_string());

    let qr_payload = format!("tonychart://link?id={pairing_id}&sec={secret}");

    let session = PairingSession {
        id: pairing_id.clone(),
        secret,
        device_name,
        platform,
        expires_at,
        status: PairingStatus::Pending,
    };

    let mut map = state.pairings.write().await;
    // Prune expired sessions opportunistically
    let now = Utc::now();
    map.retain(|_, s| s.expires_at > now);
    map.insert(pairing_id.clone(), session);

    Json(CreatePairingResponse {
        pairing_id,
        qr_payload,
        expires_at: expires_at.to_rfc3339(),
        ttl_seconds,
    })
}

#[derive(Debug, Serialize)]
pub struct PollPairingResponse {
    pub status: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub token: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub user: Option<UserPublic>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub device: Option<DeviceRecord>,
}

pub async fn poll_pairing(
    State(state): State<AppState>,
    Path(id): Path<String>,
) -> Result<Json<PollPairingResponse>, AppError> {
    let map = state.pairings.read().await;
    let session = map
        .get(&id)
        .ok_or_else(|| AppError::NotFound("pairing session not found".into()))?;

    if session.expires_at <= Utc::now() {
        return Ok(Json(PollPairingResponse {
            status: "expired".into(),
            token: None,
            user: None,
            device: None,
        }));
    }

    match &session.status {
        PairingStatus::Pending => Ok(Json(PollPairingResponse {
            status: "pending".into(),
            token: None,
            user: None,
            device: None,
        })),
        PairingStatus::Approved {
            token,
            user,
            device,
        } => Ok(Json(PollPairingResponse {
            status: "approved".into(),
            token: Some(token.clone()),
            user: Some(user.clone()),
            device: Some(device.clone()),
        })),
    }
}

#[derive(Debug, Deserialize)]
pub struct ApprovePairingRequest {
    pub pairing_id: String,
    pub secret: Option<String>,
}

#[derive(Debug, Serialize)]
pub struct ApprovePairingResponse {
    pub status: String,
    pub device: DeviceRecord,
}

pub async fn approve_pairing(
    State(state): State<AppState>,
    auth: AuthUser,
    Json(req): Json<ApprovePairingRequest>,
) -> Result<Json<ApprovePairingResponse>, AppError> {
    let (device_name, platform) = {
        let map = state.pairings.read().await;
        let session = map
            .get(&req.pairing_id)
            .ok_or_else(|| AppError::NotFound("pairing session not found".into()))?;
        if session.expires_at <= Utc::now() {
            return Err(AppError::BadRequest("pairing QR has expired".into()));
        }
        if let Some(sec) = req.secret.as_deref() {
            if sec != session.secret {
                return Err(AppError::Unauthorized("invalid pairing secret".into()));
            }
        }
        (session.device_name.clone(), session.platform.clone())
    };

    let row = sqlx::query("SELECT id, username, display_name, bio FROM users WHERE id = ?")
        .bind(&auth.user_id)
        .fetch_optional(&state.pool)
        .await?
        .ok_or_else(|| AppError::NotFound("user not found".into()))?;

    let user = UserPublic {
        id: row.get("id"),
        username: row.get("username"),
        display_name: row.get("display_name"),
        bio: row.get("bio"),
    };

    let device_id = Uuid::new_v4().to_string();
    let now = Utc::now().to_rfc3339();
    sqlx::query(
        "INSERT INTO devices (id, user_id, name, platform, last_active, created_at)
         VALUES (?, ?, ?, ?, ?, ?)",
    )
    .bind(&device_id)
    .bind(&user.id)
    .bind(&device_name)
    .bind(&platform)
    .bind(&now)
    .bind(&now)
    .execute(&state.pool)
    .await?;

    let device = DeviceRecord {
        id: device_id.clone(),
        name: device_name.clone(),
        platform: platform.clone(),
        last_active: now,
    };

    let token = mint_jwt(&user.id, &user.username, &device_id, &state.jwt_secret)?;

    {
        let mut map = state.pairings.write().await;
        if let Some(session) = map.get_mut(&req.pairing_id) {
            session.status = PairingStatus::Approved {
                token,
                user,
                device: device.clone(),
            };
        }
    }

    let _ = state.events.send(WsEvent::DevicePaired {
        pairing_id: req.pairing_id,
        device_name,
        platform,
    });

    Ok(Json(ApprovePairingResponse {
        status: "approved".into(),
        device,
    }))
}
