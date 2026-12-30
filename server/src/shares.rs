use axum::{
    extract::{Path, State},
    Json,
};
use chrono::{DateTime, Duration, Utc};
use rand::{distributions::Alphanumeric, Rng};
use serde::{Deserialize, Serialize};
use sqlx::Row;

use crate::{auth::AuthUser, error::AppError, state::AppState};

const MAX_TTL_SECONDS: i64 = 60 * 60 * 24 * 30; // 30 days
const MIN_TTL_SECONDS: i64 = 60; // 1 minute
const MAX_SNAPSHOT_BYTES: usize = 512 * 1024; // 512 KiB encrypted snapshot blob

#[derive(Debug, Deserialize)]
pub struct CreateShareRequest {
    pub chat_id: String,
    pub mode: String, // "live_invite" | "read_only_snapshot" | "disappearing_timer"
    pub ttl_seconds: i64,
    pub max_uses: Option<i64>,
    /// Client-encrypted snapshot payload (server never receives the `#key=` fragment).
    pub ciphertext: Option<String>,
}

#[derive(Debug, Serialize)]
pub struct ShareRecord {
    pub token: String,
    pub short_code: String,
    pub chat_id: String,
    pub mode: String,
    pub max_uses: Option<i64>,
    pub uses_count: i64,
    pub revoked: bool,
    pub expires_at: String,
    pub created_at: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub ciphertext: Option<String>,
}

#[derive(Debug, Serialize)]
pub struct ShareListResponse {
    pub shares: Vec<ShareRecord>,
}

#[derive(Debug, Serialize)]
pub struct RevokeShareResponse {
    pub token: String,
    pub revoked: bool,
}

fn generate_share_token() -> String {
    rand::thread_rng()
        .sample_iter(&Alphanumeric)
        .take(18)
        .map(char::from)
        .collect()
}

fn generate_short_code() -> String {
    const ALPHABET: &[u8] = b"ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
    let mut rng = rand::thread_rng();
    let p1: String = (0..4)
        .map(|_| ALPHABET[rng.gen_range(0..ALPHABET.len())] as char)
        .collect();
    let p2: String = (0..4)
        .map(|_| ALPHABET[rng.gen_range(0..ALPHABET.len())] as char)
        .collect();
    format!("TMP-{p1}-{p2}")
}

pub async fn create_share(
    State(state): State<AppState>,
    auth: AuthUser,
    Json(req): Json<CreateShareRequest>,
) -> Result<Json<ShareRecord>, AppError> {
    let chat_id = req.chat_id.trim();
    if chat_id.is_empty() || chat_id.len() > 128 {
        return Err(AppError::BadRequest("invalid chat_id".into()));
    }

    let mode = req.mode.trim();
    if !matches!(mode, "live_invite" | "read_only_snapshot" | "disappearing_timer") {
        return Err(AppError::BadRequest(
            "mode must be live_invite, read_only_snapshot, or disappearing_timer".into(),
        ));
    }

    let ttl = req.ttl_seconds.clamp(MIN_TTL_SECONDS, MAX_TTL_SECONDS);
    let max_uses = req.max_uses.filter(|&n| n > 0).map(|n| n.min(1000));

    if mode == "read_only_snapshot" {
        let ct = req
            .ciphertext
            .as_deref()
            .filter(|s| !s.trim().is_empty())
            .ok_or_else(|| {
                AppError::BadRequest("read_only_snapshot requires encrypted ciphertext".into())
            })?;
        if ct.len() > MAX_SNAPSHOT_BYTES {
            return Err(AppError::PayloadTooLarge(
                "encrypted snapshot exceeds 512 KiB limit".into(),
            ));
        }
    }

    let token = generate_share_token();
    let short_code = generate_short_code();
    let now = Utc::now();
    let expires_at = (now + Duration::seconds(ttl)).to_rfc3339();
    let created_at = now.to_rfc3339();

    sqlx::query(
        "INSERT INTO share_links (token, short_code, chat_id, creator_id, mode, ciphertext, max_uses, uses_count, revoked, expires_at, created_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, 0, 0, ?, ?)",
    )
    .bind(&token)
    .bind(&short_code)
    .bind(chat_id)
    .bind(&auth.user_id)
    .bind(mode)
    .bind(req.ciphertext.as_deref())
    .bind(max_uses)
    .bind(&expires_at)
    .bind(&created_at)
    .execute(&state.pool)
    .await?;

    Ok(Json(ShareRecord {
        token,
        short_code,
        chat_id: chat_id.to_string(),
        mode: mode.to_string(),
        max_uses,
        uses_count: 0,
        revoked: false,
        expires_at,
        created_at,
        ciphertext: None,
    }))
}

/// Public fetch for an invite or client-encrypted snapshot link by token OR short code.
/// Enforces revocation, expiry, and `max_uses` atomically.
pub async fn get_share(
    State(state): State<AppState>,
    Path(token_or_code): Path<String>,
) -> Result<Json<ShareRecord>, AppError> {
    let lookup = token_or_code.trim();
    let row = sqlx::query(
        "SELECT token, short_code, chat_id, mode, ciphertext, max_uses, uses_count, revoked, expires_at, created_at
         FROM share_links WHERE token = ? OR UPPER(short_code) = UPPER(?)",
    )
    .bind(lookup)
    .bind(lookup)
    .fetch_optional(&state.pool)
    .await?
    .ok_or_else(|| AppError::NotFound("share link or code not found".into()))?;

    let token: String = row.get("token");

    let revoked: i64 = row.get("revoked");
    if revoked != 0 {
        return Err(AppError::Gone("share link has been revoked".into()));
    }

    let expires_at_str: String = row.get("expires_at");
    let expires_at = DateTime::parse_from_rfc3339(&expires_at_str)
        .map_err(|_| AppError::Internal("invalid expires_at timestamp".into()))?
        .with_timezone(&Utc);
    if Utc::now() > expires_at {
        return Err(AppError::Gone("share link has expired".into()));
    }

    let max_uses: Option<i64> = row.get("max_uses");
    let uses_count: i64 = row.get("uses_count");
    if let Some(limit) = max_uses {
        if uses_count >= limit {
            return Err(AppError::Gone("share link reached its max uses".into()));
        }
    }

    let updated = sqlx::query(
        "UPDATE share_links SET uses_count = uses_count + 1
         WHERE token = ? AND revoked = 0 AND (max_uses IS NULL OR uses_count < max_uses)",
    )
    .bind(&token)
    .execute(&state.pool)
    .await?;

    if updated.rows_affected() == 0 {
        return Err(AppError::Gone("share link is no longer available".into()));
    }

    Ok(Json(ShareRecord {
        token,
        short_code: row.get("short_code"),
        chat_id: row.get("chat_id"),
        mode: row.get("mode"),
        max_uses,
        uses_count: uses_count + 1,
        revoked: false,
        expires_at: expires_at_str,
        created_at: row.get("created_at"),
        ciphertext: row.get("ciphertext"),
    }))
}

pub async fn list_chat_shares(
    State(state): State<AppState>,
    auth: AuthUser,
    Path(chat_id): Path<String>,
) -> Result<Json<ShareListResponse>, AppError> {
    let rows = sqlx::query(
        "SELECT token, short_code, chat_id, mode, max_uses, uses_count, revoked, expires_at, created_at
         FROM share_links
         WHERE chat_id = ? AND creator_id = ?
         ORDER BY created_at DESC
         LIMIT 50",
    )
    .bind(&chat_id)
    .bind(&auth.user_id)
    .fetch_all(&state.pool)
    .await?;

    let shares = rows
        .into_iter()
        .map(|row| ShareRecord {
            token: row.get("token"),
            short_code: row.get("short_code"),
            chat_id: row.get("chat_id"),
            mode: row.get("mode"),
            max_uses: row.get("max_uses"),
            uses_count: row.get("uses_count"),
            revoked: row.get::<i64, _>("revoked") != 0,
            expires_at: row.get("expires_at"),
            created_at: row.get("created_at"),
            ciphertext: None,
        })
        .collect();

    Ok(Json(ShareListResponse { shares }))
}

pub async fn revoke_share(
    State(state): State<AppState>,
    auth: AuthUser,
    Path(token): Path<String>,
) -> Result<Json<RevokeShareResponse>, AppError> {
    let res = sqlx::query(
        "UPDATE share_links SET revoked = 1 WHERE token = ? AND creator_id = ?",
    )
    .bind(&token)
    .bind(&auth.user_id)
    .execute(&state.pool)
    .await?;

    if res.rows_affected() == 0 {
        return Err(AppError::NotFound("share link not found".into()));
    }

    Ok(Json(RevokeShareResponse {
        token,
        revoked: true,
    }))
}
