use axum::{
    extract::{Path, State},
    Json,
};
use serde::Serialize;
use sqlx::Row;

use crate::{
    auth::AuthUser,
    error::AppError,
    state::{AppState, DeviceRecord},
};

#[derive(Debug, Serialize)]
pub struct DevicesListResponse {
    pub current_device_id: String,
    pub devices: Vec<DeviceRecord>,
}

pub async fn list_devices(
    State(state): State<AppState>,
    auth: AuthUser,
) -> Result<Json<DevicesListResponse>, AppError> {
    let rows = sqlx::query(
        "SELECT id, name, platform, last_active FROM devices WHERE user_id = ? ORDER BY created_at DESC",
    )
    .bind(&auth.user_id)
    .fetch_all(&state.pool)
    .await?;

    let devices = rows
        .into_iter()
        .map(|row| DeviceRecord {
            id: row.get("id"),
            name: row.get("name"),
            platform: row.get("platform"),
            last_active: row.get("last_active"),
        })
        .collect();

    Ok(Json(DevicesListResponse {
        current_device_id: auth.device_id,
        devices,
    }))
}

pub async fn delete_device(
    State(state): State<AppState>,
    auth: AuthUser,
    Path(id): Path<String>,
) -> Result<Json<serde_json::Value>, AppError> {
    if id == auth.device_id {
        return Err(AppError::BadRequest(
            "cannot unlink the current active device".into(),
        ));
    }

    let result = sqlx::query("DELETE FROM devices WHERE id = ? AND user_id = ?")
        .bind(&id)
        .bind(&auth.user_id)
        .execute(&state.pool)
        .await?;

    if result.rows_affected() == 0 {
        return Err(AppError::NotFound("device not found".into()));
    }

    Ok(Json(serde_json::json!({ "deleted": id })))
}
