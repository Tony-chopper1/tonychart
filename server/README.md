# server (Phase 2)

Rust backend relay (`Axum` + `Tokio` + `SQLx` + `PostgreSQL` + `Redis` + S3-compatible storage).

Planned modules:
- `auth/` — username, passkey/password, recovery key metadata
- `ws/` — real-time WebSocket message & presence relay
- `pairing/` — ephemeral QR desktop device linking
- `shares/` — expiring invite tokens & encrypted snapshot TTL blobs
- `bots/` — bot registry, webhooks, long-polling API
- `media/` — encrypted blob upload/download & privacy-proxied GIF search
