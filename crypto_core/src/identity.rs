use ed25519_dalek::{SigningKey, VerifyingKey};
use rand::rngs::OsRng;
use sha2::{Digest, Sha256};
use x25519_dalek::{PublicKey as X25519Public, StaticSecret as X25519Secret};

/// Long-term identity keypair for a user device or bot.
pub struct IdentityKeyPair {
    pub dh_secret: X25519Secret,
    pub dh_public: X25519Public,
    pub sign_key: SigningKey,
    pub verify_key: VerifyingKey,
}

impl IdentityKeyPair {
    pub fn generate() -> Self {
        let dh_secret = X25519Secret::random_from_rng(OsRng);
        let dh_public = X25519Public::from(&dh_secret);
        let sign_key = SigningKey::generate(&mut OsRng);
        let verify_key = sign_key.verifying_key();
        Self {
            dh_secret,
            dh_public,
            sign_key,
            verify_key,
        }
    }

    /// Generates a human-verifiable numeric safety fingerprint from two public keys.
    pub fn safety_fingerprint(local_pub: &[u8; 32], remote_pub: &[u8; 32]) -> String {
        let mut pair = [local_pub.as_slice(), remote_pub.as_slice()];
        pair.sort();
        let mut hasher = Sha256::new();
        hasher.update(pair[0]);
        hasher.update(pair[1]);
        let digest = hasher.finalize();

        let mut groups = Vec::with_capacity(4);
        for chunk in digest[..8].chunks_exact(2) {
            let num = u16::from_be_bytes([chunk[0], chunk[1]]) % 10000;
            groups.push(format!("{num:04}"));
        }
        groups.join(" ")
    }
}
