use argon2::{
    password_hash::{rand_core::OsRng, PasswordHash, PasswordHasher, PasswordVerifier, SaltString},
    Argon2,
};
use axum::{
    extract::{FromRequestParts, State},
    http::{header::AUTHORIZATION, request::Parts},
    Json,
};
use chrono::{Duration, Utc};
use jsonwebtoken::{decode, encode, DecodingKey, EncodingKey, Header, Validation};
use rand::seq::SliceRandom;
use serde::{Deserialize, Serialize};
use sqlx::Row;
use uuid::Uuid;

use crate::{
    error::AppError,
    state::{AppState, DeviceRecord, UserPublic},
};

#[derive(Debug, Serialize, Deserialize)]
pub struct Claims {
    pub sub: String,
    pub username: String,
    pub device_id: String,
    pub exp: usize,
}

#[derive(Debug, Clone)]
pub struct AuthUser {
    pub user_id: String,
    pub username: String,
    pub device_id: String,
}

impl FromRequestParts<AppState> for AuthUser {
    type Rejection = AppError;

    async fn from_request_parts(
        parts: &mut Parts,
        state: &AppState,
    ) -> Result<Self, Self::Rejection> {
        let auth_header = parts
            .headers
            .get(AUTHORIZATION)
            .and_then(|v| v.to_str().ok())
            .ok_or_else(|| AppError::Unauthorized("missing Authorization header".into()))?;

        let token = auth_header
            .strip_prefix("Bearer ")
            .ok_or_else(|| AppError::Unauthorized("expected Bearer token".into()))?;

        verify_jwt(token, &state.jwt_secret)
    }
}

pub fn mint_jwt(
    user_id: &str,
    username: &str,
    device_id: &str,
    secret: &str,
) -> Result<String, AppError> {
    let exp = (Utc::now() + Duration::days(30)).timestamp() as usize;
    let claims = Claims {
        sub: user_id.to_string(),
        username: username.to_string(),
        device_id: device_id.to_string(),
        exp,
    };
    encode(
        &Header::default(),
        &claims,
        &EncodingKey::from_secret(secret.as_bytes()),
    )
    .map_err(|e| AppError::Internal(format!("jwt sign failed: {e}")))
}

pub fn verify_jwt(token: &str, secret: &str) -> Result<AuthUser, AppError> {
    let data = decode::<Claims>(
        token,
        &DecodingKey::from_secret(secret.as_bytes()),
        &Validation::default(),
    )
    .map_err(|_| AppError::Unauthorized("invalid or expired token".into()))?;

    Ok(AuthUser {
        user_id: data.claims.sub,
        username: data.claims.username,
        device_id: data.claims.device_id,
    })
}

fn hash_secret(input: &str) -> Result<String, AppError> {
    let salt = SaltString::generate(&mut OsRng);
    Argon2::default()
        .hash_password(input.as_bytes(), &salt)
        .map(|h| h.to_string())
        .map_err(|e| AppError::Internal(format!("hash failed: {e}")))
}

fn verify_secret(input: &str, hash: &str) -> bool {
    PasswordHash::new(hash)
        .ok()
        .and_then(|parsed| {
            Argon2::default()
                .verify_password(input.as_bytes(), &parsed)
                .ok()
        })
        .is_some()
}

fn normalize_username(raw: &str) -> Result<String, AppError> {
    let cleaned = raw.trim().trim_start_matches('@').to_lowercase();
    if cleaned.len() < 3 || cleaned.len() > 32 {
        return Err(AppError::BadRequest(
            "username must be 3–32 characters".into(),
        ));
    }
    if !cleaned
        .chars()
        .all(|c| c.is_ascii_alphanumeric() || c == '_')
    {
        return Err(AppError::BadRequest(
            "username may only contain letters, numbers, and underscores".into(),
        ));
    }
    Ok(format!("@{cleaned}"))
}

fn generate_recovery_phrase() -> String {
    const WORDS: &[&str] = &[
        "cipher", "nebula", "quartz", "harbor", "timber", "vector", "cobalt", "signal", "prism",
        "anchor", "velvet", "orbit", "falcon", "meadow", "marble", "pulse", "glacier", "canyon",
        "beacon", "zenith", "harper", "ripple", "aurora", "comet",
    ];
    let mut rng = rand::thread_rng();
    (0..12)
        .map(|_| *WORDS.choose(&mut rng).unwrap_or(&"cipher"))
        .collect::<Vec<_>>()
        .join(" ")
}

#[derive(Debug, Deserialize)]
pub struct RegisterRequest {
    pub username: String,
    pub password: String,
    pub email: Option<String>,
    pub display_name: Option<String>,
    pub device_name: Option<String>,
    pub platform: Option<String>,
}

#[derive(Debug, Serialize)]
pub struct AuthResponse {
    pub token: String,
    pub user: UserPublic,
    pub device: DeviceRecord,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub recovery_phrase: Option<String>,
}

pub async fn register(
    State(state): State<AppState>,
    Json(req): Json<RegisterRequest>,
) -> Result<Json<AuthResponse>, AppError> {
    let username = normalize_username(&req.username)?;
    if req.password.len() < 6 {
        return Err(AppError::BadRequest(
            "password must be at least 6 characters".into(),
        ));
    }

    let existing = sqlx::query("SELECT id FROM users WHERE username = ?")
        .bind(&username)
        .fetch_optional(&state.pool)
        .await?;
    if existing.is_some() {
        return Err(AppError::Conflict("username is already taken".into()));
    }

    let user_id = Uuid::new_v4().to_string();
    let device_id = Uuid::new_v4().to_string();
    let now = Utc::now().to_rfc3339();
    let display_name = req
        .display_name
        .filter(|s| !s.trim().is_empty())
        .unwrap_or_else(|| username.trim_start_matches('@').to_string());
    let device_name = req
        .device_name
        .filter(|s| !s.trim().is_empty())
        .unwrap_or_else(|| "TonyChart Client".to_string());
    let platform = req
        .platform
        .filter(|s| !s.trim().is_empty())
        .unwrap_or_else(|| "Desktop".to_string());

    let recovery_phrase = generate_recovery_phrase();
    let password_hash = hash_secret(&req.password)?;
    let recovery_hash = hash_secret(&recovery_phrase)?;

    let email = req.email.unwrap_or_default().trim().to_lowercase();
    if !email.is_empty() {
        let parts: Vec<&str> = email.split('@').collect();
        if parts.len() != 2 || parts[0].is_empty() || !parts[1].contains('.') {
            return Err(AppError::BadRequest("invalid email address".into()));
        }
        let existing_email = sqlx::query("SELECT id FROM users WHERE email = ?")
            .bind(&email)
            .fetch_optional(&state.pool)
            .await?;
        if existing_email.is_some() {
            return Err(AppError::Conflict("email is already registered".into()));
        }
    }
    sqlx::query(
        "INSERT INTO users (id, username, email, display_name, bio, password_hash, recovery_hash, created_at)
         VALUES (?, ?, ?, ?, '', ?, ?, ?)",
    )
    .bind(&user_id)
    .bind(&username)
    .bind(&email)
    .bind(&display_name)
    .bind(&password_hash)
    .bind(&recovery_hash)
    .bind(&now)
    .execute(&state.pool)
    .await?;

    sqlx::query(
        "INSERT INTO devices (id, user_id, name, platform, last_active, created_at)
         VALUES (?, ?, ?, ?, ?, ?)",
    )
    .bind(&device_id)
    .bind(&user_id)
    .bind(&device_name)
    .bind(&platform)
    .bind(&now)
    .bind(&now)
    .execute(&state.pool)
    .await?;

    let token = mint_jwt(&user_id, &username, &device_id, &state.jwt_secret)?;

    Ok(Json(AuthResponse {
        token,
        user: UserPublic {
            id: user_id,
            username,
            display_name,
            bio: String::new(),
        },
        device: DeviceRecord {
            id: device_id,
            name: device_name,
            platform,
            last_active: now,
        },
        recovery_phrase: Some(recovery_phrase),
    }))
}

#[derive(Debug, Deserialize)]
pub struct LoginRequest {
    pub username: String,
    pub password: String,
    pub device_name: Option<String>,
    pub platform: Option<String>,
}

pub async fn login(
    State(state): State<AppState>,
    Json(req): Json<LoginRequest>,
) -> Result<Json<AuthResponse>, AppError> {
    let raw = req.username.trim().to_lowercase();
    let row = if raw.contains('@') && raw.contains('.') {
        sqlx::query(
            "SELECT id, username, display_name, bio, password_hash FROM users WHERE email = ?",
        )
        .bind(&raw)
        .fetch_optional(&state.pool)
        .await?
    } else {
        let username = normalize_username(&raw)?;
        sqlx::query(
            "SELECT id, username, display_name, bio, password_hash FROM users WHERE username = ?",
        )
        .bind(&username)
        .fetch_optional(&state.pool)
        .await?
    }
    .ok_or_else(|| AppError::Unauthorized("invalid credentials".into()))?;

    let password_hash: String = row.get("password_hash");
    if !verify_secret(&req.password, &password_hash) {
        return Err(AppError::Unauthorized("invalid credentials".into()));
    }

    let user_id: String = row.get("id");
    let username: String = row.get("username");
    let display_name: String = row.get("display_name");
    let bio: String = row.get("bio");

    let device_id = Uuid::new_v4().to_string();
    let now = Utc::now().to_rfc3339();
    let device_name = req
        .device_name
        .filter(|s| !s.trim().is_empty())
        .unwrap_or_else(|| "TonyChart Client".to_string());
    let platform = req
        .platform
        .filter(|s| !s.trim().is_empty())
        .unwrap_or_else(|| "Desktop".to_string());

    sqlx::query(
        "INSERT INTO devices (id, user_id, name, platform, last_active, created_at)
         VALUES (?, ?, ?, ?, ?, ?)",
    )
    .bind(&device_id)
    .bind(&user_id)
    .bind(&device_name)
    .bind(&platform)
    .bind(&now)
    .bind(&now)
    .execute(&state.pool)
    .await?;

    let token = mint_jwt(&user_id, &username, &device_id, &state.jwt_secret)?;

    Ok(Json(AuthResponse {
        token,
        user: UserPublic {
            id: user_id,
            username,
            display_name,
            bio,
        },
        device: DeviceRecord {
            id: device_id,
            name: device_name,
            platform,
            last_active: now,
        },
        recovery_phrase: None,
    }))
}

pub async fn me(
    State(state): State<AppState>,
    auth: AuthUser,
) -> Result<Json<UserPublic>, AppError> {
    let row = sqlx::query("SELECT id, username, display_name, bio FROM users WHERE id = ?")
        .bind(&auth.user_id)
        .fetch_optional(&state.pool)
        .await?
        .ok_or_else(|| AppError::NotFound("user not found".into()))?;

    Ok(Json(UserPublic {
        id: row.get("id"),
        username: row.get("username"),
        display_name: row.get("display_name"),
        bio: row.get("bio"),
    }))
}

#[derive(Debug, Deserialize)]
pub struct UpdateProfileRequest {
    pub display_name: Option<String>,
    pub bio: Option<String>,
}

pub async fn update_profile(
    State(state): State<AppState>,
    auth: AuthUser,
    Json(req): Json<UpdateProfileRequest>,
) -> Result<Json<UserPublic>, AppError> {
    if let Some(name) = req.display_name.as_deref() {
        let trimmed = name.trim();
        if !trimmed.is_empty() {
            sqlx::query("UPDATE users SET display_name = ? WHERE id = ?")
                .bind(trimmed)
                .bind(&auth.user_id)
                .execute(&state.pool)
                .await?;
        }
    }
    if let Some(bio) = req.bio.as_deref() {
        sqlx::query("UPDATE users SET bio = ? WHERE id = ?")
            .bind(bio.trim())
            .bind(&auth.user_id)
            .execute(&state.pool)
            .await?;
    }

    me(State(state), auth).await
}

#[derive(Debug, Deserialize)]
pub struct FirebaseExchangeRequest {
    pub uid: String,
    pub email: String,
    pub username: String,
    pub display_name: Option<String>,
    pub device_name: Option<String>,
    pub platform: Option<String>,
}

/// Exchanges an authenticated Firebase identity (Android/iOS/macOS) for a relay JWT
/// so mobile Firebase users seamlessly join real-time WebSocket chat rooms.
/// NOTE: For public production, verify the signed Firebase ID token via Google JWKS.
pub async fn firebase_exchange(
    State(state): State<AppState>,
    Json(req): Json<FirebaseExchangeRequest>,
) -> Result<Json<AuthResponse>, AppError> {
    if req.uid.trim().is_empty() || !req.email.contains('@') {
        return Err(AppError::BadRequest("invalid Firebase identity".into()));
    }
    let email = req.email.trim().to_lowercase();
    let base_handle = req
        .username
        .trim()
        .trim_start_matches('@')
        .to_lowercase()
        .chars()
        .filter(|c| c.is_ascii_alphanumeric() || *c == '_')
        .collect::<String>();
    let fallback_handle = if base_handle.len() >= 3 {
        base_handle
    } else {
        format!("user_{}", &req.uid.chars().take(6).collect::<String>().to_lowercase())
    };
    let username = format!("@{fallback_handle}");
    let now = Utc::now().to_rfc3339();
    let display_name = req
        .display_name
        .filter(|s| !s.trim().is_empty())
        .unwrap_or_else(|| fallback_handle.clone());
    let device_name = req
        .device_name
        .filter(|s| !s.trim().is_empty())
        .unwrap_or_else(|| "TonyChart Mobile".to_string());
    let platform = req
        .platform
        .filter(|s| !s.trim().is_empty())
        .unwrap_or_else(|| "Android".to_string());

    let existing = sqlx::query("SELECT id, username, display_name, bio FROM users WHERE email = ?")
        .bind(&email)
        .fetch_optional(&state.pool)
        .await?;

    let (user_id, final_username, final_display, bio) = if let Some(row) = existing {
        (
            row.get::<String, _>("id"),
            row.get::<String, _>("username"),
            row.get::<String, _>("display_name"),
            row.get::<String, _>("bio"),
        )
    } else {
        // Ensure username uniqueness if another email already holds it
        let mut candidate = username.clone();
        let taken = sqlx::query("SELECT id FROM users WHERE username = ?")
            .bind(&candidate)
            .fetch_optional(&state.pool)
            .await?;
        if taken.is_some() {
            candidate = format!("{}_{}", username, &Uuid::new_v4().simple().to_string()[..4]);
        }
        let new_id = Uuid::new_v4().to_string();
        let placeholder_hash = hash_secret(&Uuid::new_v4().to_string())?;
        sqlx::query(
            "INSERT INTO users (id, username, email, display_name, bio, password_hash, recovery_hash, created_at)
             VALUES (?, ?, ?, ?, '', ?, ?, ?)",
        )
        .bind(&new_id)
        .bind(&candidate)
        .bind(&email)
        .bind(&display_name)
        .bind(&placeholder_hash)
        .bind(&placeholder_hash)
        .bind(&now)
        .execute(&state.pool)
        .await?;
        (new_id, candidate, display_name, String::new())
    };

    let device_id = Uuid::new_v4().to_string();
    sqlx::query(
        "INSERT INTO devices (id, user_id, name, platform, last_active, created_at)
         VALUES (?, ?, ?, ?, ?, ?)",
    )
    .bind(&device_id)
    .bind(&user_id)
    .bind(&device_name)
    .bind(&platform)
    .bind(&now)
    .bind(&now)
    .execute(&state.pool)
    .await?;

    let token = mint_jwt(&user_id, &final_username, &device_id, &state.jwt_secret)?;
    Ok(Json(AuthResponse {
        token,
        user: UserPublic {
            id: user_id,
            username: final_username,
            display_name: final_display,
            bio,
        },
        device: DeviceRecord {
            id: device_id,
            name: device_name,
            platform,
            last_active: now,
        },
        recovery_phrase: None,
    }))
}
