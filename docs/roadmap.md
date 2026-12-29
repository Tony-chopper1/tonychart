# tonychart Phased Roadmap

- **Phase 1 — Basic Code & Adaptive UI** (`current`)
  - Monorepo scaffold & architecture docs
  - Flutter app for iOS, Android, Windows, Linux, macOS
  - Light & dark Telegram-inspired themes
  - Adaptive 3-pane desktop / mobile navigation
  - Interactive mock flows: Auth & recovery key, QR desktop linking, Chat list & folders, Conversation view with silent/scheduled flags, Time-based sharing (3 modes), Bot creator, Sticker/GIF picker, Settings, Hidden Vault + Decoy PIN
  - Unit & widget tests + Linux desktop build verification

- **Phase 2 — Rust Backend & Auth**
  - `server/` with Axum + Tokio + WebSocket relay
  - PostgreSQL + Redis setup (Docker Compose or local services)
  - Username + password/passkey + recovery key auth
  - Live QR code desktop pairing protocol

- **Phase 3 — E2EE Core & Sync**
  - `crypto_core/` integrated via `flutter_rust_bridge`
  - X3DH + Double Ratchet (DMs) & Sender Keys (groups)
  - Device-to-device encrypted sync & zero-knowledge cloud backup

- **Phase 4 — Time-Based Sharing, Bots & Rich Media**
  - Expiring live invites, `#key=...` encrypted snapshot blobs, disappearing timers
  - External Bot API (webhooks & WebSocket long-polling) with bot keypairs
  - Encrypted S3 media upload, WebP/Lottie sticker packs, privacy-proxied GIF search

- **Phase 5 — Hidden & Privacy Features**
  - Real dual-key encrypted hidden vault & decoy inbox
  - Anti-screenshot / privacy blur & shake/hotkey panic lock
  - Scheduled & silent message delivery engine
  - LSB/encrypted image steganography encoder & decoder
