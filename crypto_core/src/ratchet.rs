use chacha20poly1305::{
    aead::{Aead, KeyInit, Payload},
    XChaCha20Poly1305, XNonce,
};
use hkdf::Hkdf;
use rand::RngCore;
use serde::{Deserialize, Serialize};
use sha2::Sha256;
use zeroize::{Zeroize, ZeroizeOnDrop};

use crate::error::CryptoError;

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct EncryptedEnvelope {
    pub counter: u64,
    pub nonce: [u8; 24],
    pub ciphertext: Vec<u8>,
}

/// Forward-secret symmetric chain ratchet derived from an X3DH shared root key.
/// Each message uses a unique rotated key; past message keys are immediately zeroized.
#[derive(Zeroize, ZeroizeOnDrop)]
pub struct RatchetChain {
    chain_key: [u8; 32],
    counter: u64,
}

impl RatchetChain {
    pub fn from_root_key(root_key: [u8; 32], direction_label: &[u8]) -> Result<Self, CryptoError> {
        let hk = Hkdf::<Sha256>::new(Some(b"tonychart-ratchet-v1"), &root_key);
        let mut chain_key = [0u8; 32];
        hk.expand(direction_label, &mut chain_key)
            .map_err(|_| CryptoError::KdfFailed)?;
        Ok(Self {
            chain_key,
            counter: 0,
        })
    }

    fn advance_key(&mut self) -> Result<[u8; 32], CryptoError> {
        let hk = Hkdf::<Sha256>::new(None, &self.chain_key);
        let mut message_key = [0u8; 32];
        let mut next_chain_key = [0u8; 32];
        hk.expand(b"msg-key", &mut message_key)
            .map_err(|_| CryptoError::KdfFailed)?;
        hk.expand(b"next-chain", &mut next_chain_key)
            .map_err(|_| CryptoError::KdfFailed)?;
        self.chain_key.zeroize();
        self.chain_key = next_chain_key;
        Ok(message_key)
    }

    pub fn encrypt(&mut self, plaintext: &[u8]) -> Result<EncryptedEnvelope, CryptoError> {
        let counter = self.counter;
        let mut message_key = self.advance_key()?;
        self.counter += 1;

        let mut nonce = [0u8; 24];
        rand::thread_rng().fill_bytes(&mut nonce);

        let cipher = XChaCha20Poly1305::new_from_slice(&message_key)
            .map_err(|_| CryptoError::InvalidKeyLength)?;
        let aad = counter.to_be_bytes();
        let ciphertext = cipher
            .encrypt(
                XNonce::from_slice(&nonce),
                Payload {
                    msg: plaintext,
                    aad: &aad,
                },
            )
            .map_err(|_| CryptoError::EncryptionFailed)?;
        message_key.zeroize();

        Ok(EncryptedEnvelope {
            counter,
            nonce,
            ciphertext,
        })
    }

    pub fn decrypt(&mut self, env: &EncryptedEnvelope) -> Result<Vec<u8>, CryptoError> {
        if env.counter != self.counter {
            return Err(CryptoError::InvalidMessageIndex);
        }
        let mut message_key = self.advance_key()?;
        self.counter += 1;

        let cipher = XChaCha20Poly1305::new_from_slice(&message_key)
            .map_err(|_| CryptoError::InvalidKeyLength)?;
        let aad = env.counter.to_be_bytes();
        let plaintext = cipher
            .decrypt(
                XNonce::from_slice(&env.nonce),
                Payload {
                    msg: &env.ciphertext,
                    aad: &aad,
                },
            )
            .map_err(|_| CryptoError::DecryptionFailed);
        message_key.zeroize();
        plaintext
    }
}
