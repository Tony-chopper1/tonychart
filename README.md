# tonychart

End-to-end encrypted, cross-platform messaging app inspired by Telegram — built with **Flutter** (iOS, Android, Windows, Linux, macOS) and **Rust** (Axum relay server + shared crypto core via `flutter_rust_bridge`).

## Monorepo Layout

```text
tonychart/
├── app/           # Flutter client (iOS, Android, Windows, Linux, macOS)
├── crypto_core/   # Shared Rust E2EE library (Phase 3: X3DH, Double Ratchet, Sender Keys)
├── server/        # Rust Axum + Tokio backend relay (Phase 2)
└── docs/          # Architecture spec & phased roadmap
```

## Key Features (Planned Across Phases)

- **Adaptive cross-platform UI** — 3-pane desktop layout (folders/rail + chat list + active chat & info drawer) collapsing cleanly to mobile navigation.
- **End-to-End Encryption** — Zero-knowledge relay with shared Rust crypto core (`X3DH` + `Double Ratchet` for DMs, `Sender Keys` for groups).
- **Username + Recovery Key Auth & Desktop QR Linking** — No phone number required; link Windows/Linux/macOS by scanning a pairing QR from mobile.
- **Time-Based Chat Sharing** — Expiring live-chat invite links, expiring read-only snapshot links (key in URL `#fragment`), and per-chat disappearing message timers.
- **Bot Platform** — `@BotFather`-style in-app creator + webhook/WebSocket Bot API with bot E2EE keypairs & privacy mode.
- **GIFs, Stickers & Encrypted Media** — Custom WebP/Lottie sticker packs, privacy-proxied GIF search, and client-side E2EE media blobs.
- **Hidden & Privacy Features** — Hidden vault with decoy passcode, anti-screenshot / privacy blur & panic lock, silent & scheduled messages, and image steganography.

## Current Status

**Phase 1** — Basic monorepo scaffold and interactive Flutter UI shell with mock data.

## Quick Start (Phase 1)

```bash
cd app
flutter pub get
flutter run -d linux   # or android / ios / macos / windows
```

### Phase 1 Interactive Test Hints
- **Hidden Vault**: PIN `1234` unlocks the real hidden vault; PIN `0000` opens the decoy inbox.
- **Time-Based Share**: Open any chat and tap the timer/share icon in the app bar.
- **QR Desktop Link**: Open **Settings → Link Desktop Device (QR)** or toggle from the Auth screen.
- **Bots & Stickers**: Use the navigation rail (desktop) or bottom tabs (mobile) for Bots, and the smile icon inside any chat for Stickers & GIFs.
