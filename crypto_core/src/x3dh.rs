use ed25519_dalek::{Signature, Signer, Verifier, VerifyingKey};
use hkdf::Hkdf;
use rand::rngs::OsRng;
use sha2::Sha256;
use x25519_dalek::{PublicKey, StaticSecret};
use zeroize::Zeroize;

use crate::{error::CryptoError, identity::IdentityKeyPair};

/// Signed public prekey bundle published to the zero-knowledge relay.
pub struct PreKeyBundle {
    pub identity_dh_public: [u8; 32],
    pub identity_verify_key: [u8; 32],
    pub signed_prekey_public: [u8; 32],
    pub signed_prekey_signature: Vec<u8>,
}

/// Private prekey material kept strictly on device.
pub struct SignedPreKeyPair {
    pub secret: StaticSecret,
    pub public: PublicKey,
    pub signature: Vec<u8>,
}

impl SignedPreKeyPair {
    pub fn generate(identity: &IdentityKeyPair) -> Self {
        let secret = StaticSecret::random_from_rng(OsRng);
        let public = PublicKey::from(&secret);
        let signature = identity.sign_key.sign(public.as_bytes()).to_bytes().to_vec();
        Self {
            secret,
            public,
            signature,
        }
    }

    pub fn to_bundle(&self, identity: &IdentityKeyPair) -> PreKeyBundle {
        PreKeyBundle {
            identity_dh_public: *identity.dh_public.as_bytes(),
            identity_verify_key: identity.verify_key.to_bytes(),
            signed_prekey_public: *self.public.as_bytes(),
            signed_prekey_signature: self.signature.clone(),
        }
    }
}

/// Output produced by initiator (Alice) to start a session with responder (Bob).
pub struct X3dhInitResult {
    pub shared_secret: [u8; 32],
    pub ephemeral_public: [u8; 32],
}

/// Initiator performs X3DH-style agreement against responder's signed PreKeyBundle.
pub fn initiate_x3dh(
    alice_identity: &IdentityKeyPair,
    bob_bundle: &PreKeyBundle,
) -> Result<X3dhInitResult, CryptoError> {
    let verify_key = VerifyingKey::from_bytes(&bob_bundle.identity_verify_key)
        .map_err(|_| CryptoError::InvalidSignature)?;
    let sig = Signature::from_slice(&bob_bundle.signed_prekey_signature)
        .map_err(|_| CryptoError::InvalidSignature)?;
    verify_key
        .verify(&bob_bundle.signed_prekey_public, &sig)
        .map_err(|_| CryptoError::InvalidSignature)?;

    let eph_secret = StaticSecret::random_from_rng(OsRng);
    let eph_public = PublicKey::from(&eph_secret);
    let bob_ik = PublicKey::from(bob_bundle.identity_dh_public);
    let bob_spk = PublicKey::from(bob_bundle.signed_prekey_public);

    let dh1 = alice_identity.dh_secret.diffie_hellman(&bob_spk);
    let dh2 = eph_secret.diffie_hellman(&bob_ik);
    let dh3 = eph_secret.diffie_hellman(&bob_spk);

    let shared_secret = derive_root_key(dh1.as_bytes(), dh2.as_bytes(), dh3.as_bytes())?;
    Ok(X3dhInitResult {
        shared_secret,
        ephemeral_public: *eph_public.as_bytes(),
    })
}

/// Responder computes the identical shared secret from initiator's identity + ephemeral public key.
pub fn respond_x3dh(
    bob_identity: &IdentityKeyPair,
    bob_spk: &SignedPreKeyPair,
    alice_identity_public: &[u8; 32],
    alice_ephemeral_public: &[u8; 32],
) -> Result<[u8; 32], CryptoError> {
    let alice_ik = PublicKey::from(*alice_identity_public);
    let alice_ek = PublicKey::from(*alice_ephemeral_public);

    let dh1 = bob_spk.secret.diffie_hellman(&alice_ik);
    let dh2 = bob_identity.dh_secret.diffie_hellman(&alice_ek);
    let dh3 = bob_spk.secret.diffie_hellman(&alice_ek);

    derive_root_key(dh1.as_bytes(), dh2.as_bytes(), dh3.as_bytes())
}

fn derive_root_key(dh1: &[u8], dh2: &[u8], dh3: &[u8]) -> Result<[u8; 32], CryptoError> {
    let mut ikm = Vec::with_capacity(96);
    ikm.extend_from_slice(dh1);
    ikm.extend_from_slice(dh2);
    ikm.extend_from_slice(dh3);

    let hk = Hkdf::<Sha256>::new(Some(b"tonychart-x3dh-v1"), &ikm);
    let mut out = [0u8; 32];
    hk.expand(b"root-key", &mut out)
        .map_err(|_| CryptoError::KdfFailed)?;
    ikm.zeroize();
    Ok(out)
}
