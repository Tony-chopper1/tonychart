# tonychart-server (Phase 2)

Rust backend built with **Axum**, **Tokio**, **SQLx (SQLite local dev default, Postgres-ready schema)**, **Argon2id**, **JWT**, and **WebSocket** pub/sub relay.

## Quick Start (Zero Docker Required)

```bash
cd server
cargo run
```

Server starts on `http://127.0.0.1:8080` and automatically initializes `tonychart.db`.

## Endpoints

- `GET  /api/health` — liveness & version check
- `POST /api/auth/register` — create account (username, password, display_name) → returns JWT + device + 12-word recovery key
- `POST /api/auth/login` — sign in → returns JWT + device
- `GET  /api/auth/me` — authenticated profile
- `POST /api/pairing/create` — desktop generates ephemeral 60s QR pairing challenge
- `GET  /api/pairing/poll/:id` — desktop polls pairing status (`pending` / `approved` / `expired`)
- `POST /api/pairing/approve` — authenticated device approves a pairing ID and mints a desktop JWT
- `GET  /api/devices` — list linked devices for current user
- `DELETE /api/devices/:id` — unlink a device
- `GET  /api/messages/:chat_id` — fetch persisted encrypted message envelopes
- `GET  /api/ws?token=<jwt>` — real-time WebSocket relay (`send_message`, `typing`, `ping`, `paired`)

## Tests

```bash
cargo test
```
