use argon2::Argon2;

use crate::error::CryptoError;

/// Derives an independent 256-bit vault key from a 4-digit PIN + per-device salt.
/// Distinct PINs (real vs decoy) yield cryptographically unrelated keys.
pub fn derive_vault_key(pin: &str, salt: &[u8]) -> Result<[u8; 32], CryptoError> {
    let mut key = [0u8; 32];
    Argon2::default()
        .hash_password_into(pin.as_bytes(), salt, &mut key)
        .map_err(|_| CryptoError::KdfFailed)?;
    Ok(key)
}
