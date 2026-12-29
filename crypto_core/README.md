# crypto_core (Phase 3)

Shared Rust end-to-end encryption core compiled for iOS, Android, Windows, Linux, and macOS via `flutter_rust_bridge`.

Planned modules:
- `identity/` — Ed25519/X25519 identity keys & recovery key derivation
- `x3dh/` — initial asynchronous session agreement
- `ratchet/` — Double Ratchet for 1:1 DMs and bot DMs
- `sender_keys/` — Sender Keys for group chats
- `vault/` — dual-PIN key derivation for real hidden vault vs decoy inbox
- `stego/` — encrypted payload embedding/extraction for image steganography
