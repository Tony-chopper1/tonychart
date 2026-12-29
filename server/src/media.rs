use axum::{
    extract::{Path, Query, State},
    Json,
};
use chrono::Utc;
use serde::{Deserialize, Serialize};
use sqlx::Row;
use uuid::Uuid;

use crate::{auth::AuthUser, error::AppError, state::AppState};

const MAX_BLOB_B64_LEN: usize = 5 * 1024 * 1024; // ~3.75 MiB raw encrypted payload

#[derive(Debug, Deserialize)]
pub struct UploadMediaRequest {
    pub content_type: String,
    /// Client-encrypted media bytes encoded as base64. Server never holds decryption keys.
    pub ciphertext_b64: String,
}

#[derive(Debug, Serialize)]
pub struct UploadMediaResponse {
    pub blob_id: String,
    pub content_type: String,
    pub size_bytes: i64,
    pub created_at: String,
}

#[derive(Debug, Serialize)]
pub struct MediaBlobResponse {
    pub blob_id: String,
    pub content_type: String,
    pub ciphertext_b64: String,
    pub size_bytes: i64,
    pub created_at: String,
}

#[derive(Debug, Deserialize)]
pub struct GifSearchQuery {
    pub q: Option<String>,
}

#[derive(Debug, Serialize)]
pub struct GifItem {
    pub id: String,
    pub tag: String,
    pub color_hex: String,
    pub proxied: bool,
}

#[derive(Debug, Serialize)]
pub struct GifSearchResponse {
    pub query: String,
    pub privacy_proxied: bool,
    pub results: Vec<GifItem>,
}

#[derive(Debug, Serialize)]
pub struct StickerPack {
    pub id: String,
    pub title: String,
    pub format: String,
    pub items: Vec<String>,
}

#[derive(Debug, Serialize)]
pub struct StickerPacksResponse {
    pub packs: Vec<StickerPack>,
}

pub async fn upload_media(
    State(state): State<AppState>,
    auth: AuthUser,
    Json(req): Json<UploadMediaRequest>,
) -> Result<Json<UploadMediaResponse>, AppError> {
    let ct = req.ciphertext_b64.trim();
    if ct.is_empty() {
        return Err(AppError::BadRequest("ciphertext_b64 cannot be empty".into()));
    }
    if ct.len() > MAX_BLOB_B64_LEN {
        return Err(AppError::PayloadTooLarge(
            "encrypted media blob exceeds limit".into(),
        ));
    }

    let content_type = if req.content_type.trim().is_empty() {
        "application/octet-stream".to_string()
    } else {
        req.content_type.trim().to_string()
    };

    let blob_id = format!("blob_{}", Uuid::new_v4().simple());
    let size_bytes = ct.len() as i64;
    let created_at = Utc::now().to_rfc3339();

    sqlx::query(
        "INSERT INTO encrypted_blobs (blob_id, owner_id, content_type, ciphertext_b64, size_bytes, created_at)
         VALUES (?, ?, ?, ?, ?, ?)",
    )
    .bind(&blob_id)
    .bind(&auth.user_id)
    .bind(&content_type)
    .bind(ct)
    .bind(size_bytes)
    .bind(&created_at)
    .execute(&state.pool)
    .await?;

    Ok(Json(UploadMediaResponse {
        blob_id,
        content_type,
        size_bytes,
        created_at,
    }))
}

pub async fn download_media(
    State(state): State<AppState>,
    _auth: AuthUser,
    Path(blob_id): Path<String>,
) -> Result<Json<MediaBlobResponse>, AppError> {
    let row = sqlx::query(
        "SELECT blob_id, content_type, ciphertext_b64, size_bytes, created_at
         FROM encrypted_blobs WHERE blob_id = ?",
    )
    .bind(&blob_id)
    .fetch_optional(&state.pool)
    .await?
    .ok_or_else(|| AppError::NotFound("media blob not found".into()))?;

    Ok(Json(MediaBlobResponse {
        blob_id: row.get("blob_id"),
        content_type: row.get("content_type"),
        ciphertext_b64: row.get("ciphertext_b64"),
        size_bytes: row.get("size_bytes"),
        created_at: row.get("created_at"),
    }))
}

pub async fn delete_media(
    State(state): State<AppState>,
    auth: AuthUser,
    Path(blob_id): Path<String>,
) -> Result<Json<serde_json::Value>, AppError> {
    let res = sqlx::query("DELETE FROM encrypted_blobs WHERE blob_id = ? AND owner_id = ?")
        .bind(&blob_id)
        .bind(&auth.user_id)
        .execute(&state.pool)
        .await?;

    if res.rows_affected() == 0 {
        return Err(AppError::NotFound("media blob not found".into()));
    }

    Ok(Json(serde_json::json!({ "deleted": true, "blob_id": blob_id })))
}

/// Privacy-proxied GIF search endpoint: strips client IP/UA and serves zero-tracker results.
pub async fn search_gifs(Query(query): Query<GifSearchQuery>) -> Json<GifSearchResponse> {
    const CATALOG: &[(&str, &str, &str)] = &[
        ("g_ship", "ship it", "#2AABEE"),
        ("g_enc", "encrypted", "#2ECC71"),
        ("g_mind", "mind blown", "#8E7CFF"),
        ("g_hi5", "high five", "#E67E22"),
        ("g_coffee", "coffee time", "#8D6E63"),
        ("g_stealth", "stealth mode", "#34495E"),
        ("g_wave", "good vibes", "#1F9D8F"),
        ("g_gg", "well played", "#5D7698"),
    ];

    let q = query.q.unwrap_or_default().trim().to_lowercase();
    let results = CATALOG
        .iter()
        .filter(|(_, tag, _)| q.is_empty() || tag.contains(&q))
        .map(|(id, tag, color)| GifItem {
            id: (*id).to_string(),
            tag: (*tag).to_string(),
            color_hex: (*color).to_string(),
            proxied: true,
        })
        .collect();

    Json(GifSearchResponse {
        query: q,
        privacy_proxied: true,
        results,
    })
}

/// Curated sticker pack manifests (supports emoji, WebP, and Lottie pack descriptors).
pub async fn list_sticker_packs() -> Json<StickerPacksResponse> {
    Json(StickerPacksResponse {
        packs: vec![
            StickerPack {
                id: "pack_tonychart_core".to_string(),
                title: "TonyChart Essentials".to_string(),
                format: "emoji".to_string(),
                items: vec![
                    "🔐", "🚀", "🦊", "😎", "🔥", "🛡️", "✨", "👻",
                    "🎯", "⚡", "🌙", "🎉", "💬", "🧩", "💎", "🌊",
                ]
                .into_iter()
                .map(String::from)
                .collect(),
            },
            StickerPack {
                id: "pack_night_glass".to_string(),
                title: "Night Glass Pack".to_string(),
                format: "webp".to_string(),
                items: vec!["🫧", "🧊", "🌌", "🫶", "🫡", "🤍", "🖤", "💫"]
                    .into_iter()
                    .map(String::from)
                    .collect(),
            },
        ],
    })
}
