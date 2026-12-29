# tonychart Phased Roadmap

- **Phase 1 — Basic Code & Adaptive UI** (`done`)
  - Monorepo scaffold & architecture docs
  - Flutter app for iOS, Android, Windows, Linux, macOS
  - Light & dark liquid-glass themes (OLED matte dark default, calm crystal-water light)
  - Adaptive 3-pane desktop / mobile navigation
  - Interactive flows: Auth & recovery key, QR desktop linking, Chat list & folders, Conversation view with silent/scheduled flags, Time-based sharing (3 modes), Sticker/GIF picker, Settings, Hidden Vault + Decoy PIN
  - Unit & widget tests + Linux desktop build verification

- **Phase 2 — Rust Backend & Auth** (`done`)
  - `server/` with Axum + Tokio + WebSocket relay
  - SQLite zero-Docker local dev + Docker Compose for PostgreSQL + Redis
  - Username + email + password + recovery key auth
  - Live QR code desktop pairing protocol

- **Phase 3 — E2EE Core & Sync** (`done`)
  - `crypto_core/` with X3DH + Double Ratchet (DMs), Sender Keys (groups), snapshot encryption, and dual-PIN vault KDF
  - Client `E2eeService` safety fingerprints & secure `#key=` fragment keys

- **Phase 4 — Time-Based Sharing & Rich Media** (`done`)
  - Live expiring invites & client-encrypted `#key=...` snapshot API (`POST/GET/DELETE /api/shares`) with authenticated sealing/opening and max-use / revocation enforcement
  - Disappearing message timers & active-link management with one-click revoke
  - Encrypted media blob upload/download API (`/api/media`), sticker pack manifest (`/api/stickers/packs`), and privacy-proxied GIF search (`/api/gifs/search`)
  - Bot feature removed per user request

- **Phase 5 — Hidden & Privacy Features** (`done`)
  - Dual-key hashed hidden vault & decoy inbox (distinct real vs decoy 256-bit keys, constant-time verify, no plaintext PIN stored)
  - Anti-screenshot lifecycle privacy blur (`WidgetsBindingObserver`) & `Ctrl+Shift+L` / `Cmd+Shift+L` instant panic lock
  - Scheduled & silent message delivery engine (`server/src/scheduled.rs` + background Tokio dispatcher + client timer promotion)
  - Real LSB/encrypted image steganography encoder & decoder (`app/lib/data/services/stego_service.dart`)
