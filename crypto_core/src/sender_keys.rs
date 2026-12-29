use rand::RngCore;
use zeroize::{Zeroize, ZeroizeOnDrop};

use crate::{
    error::CryptoError,
    ratchet::{EncryptedEnvelope, RatchetChain},
};

/// Sender Key for efficient E2EE group messaging.
/// Rotate immediately whenever a member leaves or is removed from the group.
#[derive(Zeroize, ZeroizeOnDrop)]
pub struct GroupSenderKey {
    seed: [u8; 32],
    #[zeroize(skip)]
    chain: RatchetChain,
}

impl GroupSenderKey {
    pub fn generate() -> Result<Self, CryptoError> {
        let mut seed = [0u8; 32];
        rand::thread_rng().fill_bytes(&mut seed);
        Self::from_seed(seed)
    }

    pub fn from_seed(seed: [u8; 32]) -> Result<Self, CryptoError> {
        let chain = RatchetChain::from_root_key(seed, b"group-sender-key")?;
        Ok(Self { seed, chain })
    }

    pub fn export_seed(&self) -> [u8; 32] {
        self.seed
    }

    pub fn encrypt(&mut self, plaintext: &[u8]) -> Result<EncryptedEnvelope, CryptoError> {
        self.chain.encrypt(plaintext)
    }

    pub fn decrypt(&mut self, env: &EncryptedEnvelope) -> Result<Vec<u8>, CryptoError> {
        self.chain.decrypt(env)
    }
}
