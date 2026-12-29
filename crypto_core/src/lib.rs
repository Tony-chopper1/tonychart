pub mod backup;
pub mod error;
pub mod identity;
pub mod ratchet;
pub mod sender_keys;
pub mod vault;
pub mod x3dh;

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn x3dh_and_double_ratchet_round_trip_with_tamper_rejection() {
        let alice = identity::IdentityKeyPair::generate();
        let bob = identity::IdentityKeyPair::generate();
        let bob_spk = x3dh::SignedPreKeyPair::generate(&bob);
        let bob_bundle = bob_spk.to_bundle(&bob);

        // Safety fingerprints match symmetrically
        assert_eq!(
            identity::IdentityKeyPair::safety_fingerprint(
                alice.dh_public.as_bytes(),
                bob.dh_public.as_bytes()
            ),
            identity::IdentityKeyPair::safety_fingerprint(
                bob.dh_public.as_bytes(),
                alice.dh_public.as_bytes()
            )
        );

        let init = x3dh::initiate_x3dh(&alice, &bob_bundle).unwrap();
        let resp_secret = x3dh::respond_x3dh(
            &bob,
            &bob_spk,
            alice.dh_public.as_bytes(),
            &init.ephemeral_public,
        )
        .unwrap();
        assert_eq!(init.shared_secret, resp_secret);

        let mut alice_send = ratchet::RatchetChain::from_root_key(init.shared_secret, b"a->b").unwrap();
        let mut bob_recv = ratchet::RatchetChain::from_root_key(resp_secret, b"a->b").unwrap();

        let env1 = alice_send.encrypt(b"hello tonychart e2ee").unwrap();
        let env2 = alice_send.encrypt(b"second forward-secret message").unwrap();
        assert_ne!(env1.nonce, env2.nonce);

        assert_eq!(bob_recv.decrypt(&env1).unwrap(), b"hello tonychart e2ee");

        // Tampering with ciphertext must fail authentication
        let mut tampered = env2.clone();
        tampered.ciphertext[0] ^= 0xFF;
        assert!(bob_recv.decrypt(&tampered).is_err());
    }

    #[test]
    fn sender_key_group_encryption_and_rotation() {
        let mut sender = sender_keys::GroupSenderKey::generate().unwrap();
        let mut member = sender_keys::GroupSenderKey::from_seed(sender.export_seed()).unwrap();

        let env = sender.encrypt(b"group message #1").unwrap();
        assert_eq!(member.decrypt(&env).unwrap(), b"group message #1");

        // Rotate after member removal — old key cannot decrypt new messages
        let mut rotated = sender_keys::GroupSenderKey::generate().unwrap();
        let secret_after_removal = rotated.encrypt(b"after removal").unwrap();
        assert!(member.decrypt(&secret_after_removal).is_err());
    }

    #[test]
    fn snapshot_fragment_key_seal_and_open() {
        let snap = backup::seal_snapshot(b"frozen chat snapshot payload").unwrap();
        let opened = backup::open_snapshot(&snap.blob_b64, &snap.fragment_key_b64).unwrap();
        assert_eq!(opened, b"frozen chat snapshot payload");

        // Wrong fragment key fails
        let wrong = backup::seal_snapshot(b"other").unwrap();
        assert!(backup::open_snapshot(&snap.blob_b64, &wrong.fragment_key_b64).is_err());
    }

    #[test]
    fn dual_pin_vault_derives_distinct_keys() {
        let salt = b"tonychart-device-salt-01";
        let real_key = vault::derive_vault_key("2580", salt).unwrap();
        let decoy_key = vault::derive_vault_key("0000", salt).unwrap();
        assert_ne!(real_key, decoy_key);
    }
}
