use base64::{engine::general_purpose::URL_SAFE_NO_PAD, Engine as _};
use chacha20poly1305::{
    aead::{Aead, KeyInit},
    XChaCha20Poly1305, XNonce,
};
use rand::RngCore;
use zeroize::Zeroize;

use crate::error::CryptoError;

/// Client-encrypted blob returned with a URL-fragment key (`#key=...`).
/// The server stores only `blob_b64` and never receives `fragment_key_b64`.
pub struct EncryptedSnapshot {
    pub blob_b64: String,
    pub fragment_key_b64: String,
}

pub fn seal_snapshot(plaintext: &[u8]) -> Result<EncryptedSnapshot, CryptoError> {
    let mut key = [0u8; 32];
    let mut nonce = [0u8; 24];
    rand::thread_rng().fill_bytes(&mut key);
    rand::thread_rng().fill_bytes(&mut nonce);

    let cipher =
        XChaCha20Poly1305::new_from_slice(&key).map_err(|_| CryptoError::InvalidKeyLength)?;
    let ciphertext = cipher
        .encrypt(XNonce::from_slice(&nonce), plaintext)
        .map_err(|_| CryptoError::EncryptionFailed)?;

    let mut combined = Vec::with_capacity(24 + ciphertext.len());
    combined.extend_from_slice(&nonce);
    combined.extend_from_slice(&ciphertext);

    let fragment_key_b64 = URL_SAFE_NO_PAD.encode(key);
    key.zeroize();

    Ok(EncryptedSnapshot {
        blob_b64: URL_SAFE_NO_PAD.encode(combined),
        fragment_key_b64,
    })
}

pub fn open_snapshot(blob_b64: &str, fragment_key_b64: &str) -> Result<Vec<u8>, CryptoError> {
    let combined = URL_SAFE_NO_PAD
        .decode(blob_b64)
        .map_err(|_| CryptoError::InvalidBase64)?;
    let mut key_bytes = URL_SAFE_NO_PAD
        .decode(fragment_key_b64)
        .map_err(|_| CryptoError::InvalidBase64)?;

    if combined.len() < 24 || key_bytes.len() != 32 {
        key_bytes.zeroize();
        return Err(CryptoError::InvalidKeyLength);
    }

    let (nonce, ciphertext) = combined.split_at(24);
    let cipher =
        XChaCha20Poly1305::new_from_slice(&key_bytes).map_err(|_| CryptoError::InvalidKeyLength)?;
    let plaintext = cipher
        .decrypt(XNonce::from_slice(nonce), ciphertext)
        .map_err(|_| CryptoError::DecryptionFailed);
    key_bytes.zeroize();
    plaintext
}
