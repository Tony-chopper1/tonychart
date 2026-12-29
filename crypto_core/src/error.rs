use thiserror::Error;

#[derive(Debug, Error)]
pub enum CryptoError {
    #[error("encryption failed")]
    EncryptionFailed,
    #[error("decryption failed (authentication tag mismatch or wrong key)")]
    DecryptionFailed,
    #[error("invalid key length")]
    InvalidKeyLength,
    #[error("invalid base64 encoding")]
    InvalidBase64,
    #[error("invalid signature on signed prekey")]
    InvalidSignature,
    #[error("key derivation failed")]
    KdfFailed,
    #[error("stale or skipped message index")]
    InvalidMessageIndex,
}
