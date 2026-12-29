# tonychart Architecture

## High-Level System Design

```text
Flutter Clients (iOS, Android, Windows, Linux, macOS)
   │  ├── UI Layer (MVVM: Views + ChangeNotifier ViewModels)
   │  ├── Domain Layer (Models & Use Cases)
   │  ├── Data Layer (Repositories & Services)
   │  └── Rust Crypto Core (flutter_rust_bridge — Phase 3)
   │
   ▼  TLS + WebSocket / HTTPS (ciphertext only)
Rust Backend Server (Axum + Tokio — Phase 2)
   ├── PostgreSQL  (accounts, prekeys, encrypted backups, bot registry, share metadata)
   ├── Redis       (ephemeral QR pairing tokens, presence, pub/sub fanout, rate limits)
   └── S3 Storage  (client-encrypted media blobs, encrypted snapshot blobs, sticker packs)
```

## Security & E2EE Principles

1. **Zero-knowledge relay**: Messages, media, stickers sent privately, and cloud backups are encrypted client-side before upload.
2. **DM Encryption**: X3DH initial key agreement + Double Ratchet per conversation.
3. **Group Encryption**: Sender Keys per group device cohort (rotates on member removal).
4. **No phone number required**: Identity is tied to username, passkey/password, and cryptographic recovery key.
5. **QR Device Linking**: Desktop generates an ephemeral X25519 pairing key displayed as a QR code. Mobile scans, approves, and transfers encrypted session/history keys directly via ephemeral relay channel.
6. **Time-Based Chat Sharing**:
   - *Live invite links*: Short-lived server token with expiry & max-use cap.
   - *Read-only snapshots*: Client encrypts selected messages with a random key, uploads ciphertext with TTL, and encodes the key in the URL fragment (`#key=...`) so the server never sees it.
   - *Disappearing messages*: Per-chat TTL enforced both locally and via server expiration sweep.
7. **Bots with E2EE**: Each bot holds its own identity keypair. In privacy mode (default), bots only receive `/commands` and explicit `@mentions`.
8. **Hidden Vault & Decoy PIN**: Distinct PIN hashes derive separate local encrypted vault keys (`real` vs `decoy`).

## Flutter Client Layering (`app/lib/`)

```text
lib/
├── main.dart
├── data/
│   ├── models/          # Raw/DTO models (future API & local DB)
│   ├── repositories/    # Single source of truth exposing domain models
│   └── services/        # Mock services in Phase 1; WS/HTTP/FRB in Phase 2+
├── domain/
│   ├── models/          # Clean immutable domain models
│   └── use_cases/       # Cross-repository business logic (added as needed)
└── ui/
    ├── core/            # Theme, palette, responsive breakpoints, shared widgets
    └── features/
        ├── app_shell/   # Adaptive 3-pane desktop / mobile navigation shell
        ├── auth/        # Login/Register, recovery key, QR desktop linking
        ├── bots/        # @BotFather-style creator & bot directory
        ├── chats/       # Chat list, folders, conversation, composer, stickers/GIFs
        ├── settings/    # Privacy, devices, backup, panic lock, steganography
        ├── share/       # Time-based share modal (invite, snapshot, disappearing timer)
        └── vault/       # Hidden vault & decoy PIN lock screen
```
