<div align="center">

<img src="app/assets/logo.png" alt="TonyChart Logo" width="132" />

# TonyChart

### Privacy-First, End-to-End Encrypted Cross-Platform Messaging

*Liquid-glass design meets zero-knowledge cryptography — built with **Flutter**, **Rust (Axum)**, and **Firebase Auth**.*

<p>
  <img alt="Version" src="https://img.shields.io/badge/release-v0.6.2-5EB5F7?style=for-the-badge" />
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-3.47-02569B?style=for-the-badge&logo=flutter&logoColor=white" />
  <img alt="Rust" src="https://img.shields.io/badge/Rust-Axum%20%2B%20Tokio-000000?style=for-the-badge&logo=rust&logoColor=white" />
  <img alt="Firebase" src="https://img.shields.io/badge/Firebase-Auth-FFCA28?style=for-the-badge&logo=firebase&logoColor=black" />
  <img alt="Platforms" src="https://img.shields.io/badge/Android%20%7C%20iOS%20%7C%20Linux%20%7C%20Windows%20%7C%20macOS-1F9D8F?style=for-the-badge" />
</p>

<p>
  <a href="#screenshots">Screenshots</a> &nbsp;&middot;&nbsp;
  <a href="#features">Features</a> &nbsp;&middot;&nbsp;
  <a href="#hidden-features">Hidden Features</a> &nbsp;&middot;&nbsp;
  <a href="#architecture">Architecture</a> &nbsp;&middot;&nbsp;
  <a href="#getting-started">Getting Started</a> &nbsp;&middot;&nbsp;
  <a href="#security-model">Security</a>
</p>

</div>

---

# What Is TonyChart

**TonyChart** is an **end-to-end encrypted (E2EE)** cross-platform messaging application engineered from the ground up for **privacy, speed, and refined visual design**. It runs across **Android, iOS, Linux, Windows, and macOS** from a single Flutter codebase backed by **Firebase Cloud Firestore** (with an optional self-hosted **Rust Axum relay server**) and a dedicated **Rust cryptographic core**.

Unlike conventional messengers, TonyChart **never requires a phone number**. Every user signs in with **Google / Email (Firebase Auth)** or a **username + password + 12-word recovery key**, receives a permanent unique **`TC-XXXX-XXXX` Contact ID**, and can share chats via **time-limited encrypted links** where the decryption key never touches the server.

---

# Screenshots

## Mobile — Dark OLED Glass and Crystal Light Glass

<table>
  <tr>
    <td align="center">
      <img src="docs/screenshots/mobile_dark_chats.jpg" width="210" alt="Mobile Dark Chats" /><br />
      <sub><b>Dark OLED Home</b><br />Floating glass cards and bottom capsule</sub>
    </td>
    <td align="center">
      <img src="docs/screenshots/mobile_dark_groups.jpg" width="210" alt="Mobile Dark Groups" /><br />
      <sub><b>Groups Filter</b><br />Elastic liquid pill switcher</sub>
    </td>
    <td align="center">
      <img src="docs/screenshots/mobile_dark_chat.jpg" width="210" alt="Mobile Dark Chat" /><br />
      <sub><b>Dark Chat and Hidden Features</b><br />Top wave outlines, silent and stego bubble</sub>
    </td>
    <td align="center">
      <img src="docs/screenshots/mobile_light_chat.jpg" width="210" alt="Mobile Light Chat" /><br />
      <sub><b>Crystal-Water Light Mode</b><br />Overlapping reaction pills and watermark</sub>
    </td>
  </tr>
</table>

## Mobile — Auth, QR Hub, and Privacy Settings

<table>
  <tr>
    <td align="center">
      <img src="docs/screenshots/mobile_auth.jpg" width="230" alt="Mobile Firebase Auth" /><br />
      <sub><b>Sign Up and Log In</b><br />Firebase Auth, Google Sign-In, and QR Login</sub>
    </td>
    <td align="center">
      <img src="docs/screenshots/mobile_qr_scanner.jpg" width="230" alt="Mobile QR and Contacts Scanner" /><br />
      <sub><b>Add / QR Hub</b><br />Live camera scanner, Contact QR, and ID code</sub>
    </td>
    <td align="center">
      <img src="docs/screenshots/mobile_settings.jpg" width="230" alt="Mobile Settings and Privacy" /><br />
      <sub><b>Settings and Privacy Controls</b><br />Unique ID, Vault PIN, Panic Lock, and Devices</sub>
    </td>
  </tr>
</table>

## Mobile — Sharing, Hidden Actions, and Steganography

<table>
  <tr>
    <td align="center">
      <img src="docs/screenshots/mobile_time_share.jpg" width="230" alt="Mobile Time-Based Share Dialog" /><br />
      <sub><b>Time-Based Share Dialog</b><br />Expiring invites, short codes, max uses, and Revoke</sub>
    </td>
    <td align="center">
      <img src="docs/screenshots/mobile_compose_actions.jpg" width="230" alt="Mobile Compose Hidden Actions Menu" /><br />
      <sub><b>Compose Actions Menu</b><br />Photo upload, silent send, schedule, stego, and share</sub>
    </td>
    <td align="center">
      <img src="docs/screenshots/mobile_stego_bubble.jpg" width="230" alt="Mobile Encrypted Steganography Bubble" /><br />
      <sub><b>Hidden Image Payload</b><br />Tap-to-decode encrypted LSB steganography bubble</sub>
    </td>
  </tr>
</table>

## Desktop — Dark Mode, Light Mode, Sharing, and Blurred QR

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/screenshots/desktop_dark_chat.jpg" alt="Desktop Dark Mode" /><br />
      <sub><b>Desktop Dark OLED Glass</b> — 3-pane layout, outline top waves, and watermark</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/screenshots/desktop_light_chat.jpg" alt="Desktop Light Mode" /><br />
      <sub><b>Desktop Crystal-Water Light Mode</b> — Soft sea-mist backdrop and crisp bubbles</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="docs/screenshots/desktop_time_share.jpg" alt="Time-Based Chat Sharing" /><br />
      <sub><b>Time-Based Encrypted Sharing</b> — <code>#key=</code> snapshot links, TTL, and one-click Revoke</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/screenshots/desktop_qr_blurred.jpg" alt="Share Contact QR (Blurred)" /><br />
      <sub><b>Share Contact QR (Blurred)</b> — Unique <code>TC-XXXX-XXXX</code> ID and scannable link</sub>
    </td>
  </tr>
</table>

## Media Library and Privacy Blur

<table>
  <tr>
    <td align="center" width="68%">
      <img src="docs/screenshots/desktop_dark_media.jpg" alt="Desktop Media Library" /><br />
      <sub><b>Shared Media Hub</b> — Images, MP4, MP3, and auto-extracted Links with liquid pill tabs</sub>
    </td>
    <td align="center" width="32%">
      <img src="docs/screenshots/privacy_blur_preview.jpg" width="200" alt="Privacy Blur Overlay" /><br />
      <sub><b>Auto Privacy Blur</b> — Shields chats during app-switch and screenshots</sub>
    </td>
  </tr>
</table>

---

# Features

## Liquid-Glass Cross-Platform UI
- **Adaptive 3-Pane Desktop Shell**: Floating frosted vertical rail, detached rounded chat list, active conversation canvas, and collapsible chat info drawer.
- **Full-Fit Edge-to-Edge Mobile UI**: Clean `SafeArea` layout with a floating frosted bottom capsule (`Chats | Media | Add | Profile`).
- **OLED Matte Dark (Default) and Crystal-Water Light**: Pure matte black dark mode with slow-drifting subtle jewel-tone shades, paired with an eye-friendly sea-mist light mode featuring soft water ripples.
- **Refined Visual Details**:
  - Custom color-harmonized **TonyChart logo** and transparent **line-art chat watermark**
  - Subtle **outline-only animated top waves** inside every message view
  - **Elastic liquid-morphing pill tabs** (horizontal stretch, vertical squish, and spring bounce)
  - Borderless grouped message bubbles with **overlapping reaction pills**
  - **Rotating gear-only Settings icon** and **tap-to-zoom profile avatars** (`1x–4x` pinch and scroll zoom)

## Identity, Add / QR Hub, and Unique Contact IDs
- **Firebase Auth and Google Sign-In (`v7`)** on Android, iOS, and macOS (plus Email/Password on Windows and Rust server auth fallback on Linux desktop).
- **Unique Permanent User ID (`TC-XXXX-XXXX`)**: Deterministically generated for every username — share your ID instead of your phone number or email.
- **3-Tab `Add` / QR Hub**:
  1. **Scanner** — Live camera QR scanner (`mobile_scanner` on mobile) plus manual paste box to add contacts by `TC-XXXX-XXXX` ID code or approve desktop pairing QRs.
  2. **My QR** — Live 60-second rotating QR session to link Windows, Linux, or macOS desktop clients.
  3. **Share Contact** — Your scannable Contact QR carrying your display name, `@username`, and `TC-XXXX-XXXX` code.
- **12-Word Recovery Phrase** and **Editable Profile** (display name, `@username`, bio, custom profile photo upload, and **Remove photo**).

## Time-Based Chat Sharing
- **Expiring Read-Only Snapshot Links** — Client-encrypts chat history before upload (`POST /api/shares`). The **256-bit key stays strictly in the URL `#key=...` fragment** so the server never sees it.
- **Expiring Live Invite Links** — Temporary invite links with TTL (`5m` / `1h` / `24h` / `7d`) and `max_uses` enforcement (`410 Gone` once expired, exhausted, or revoked).
- **Per-Chat Disappearing Timers** and **Active Links Manager** with one-click **Revoke**.

## Media Library, Native Uploads, and Rich Messaging
- **Native Photo Sharing (`Share image`)** — Separate from encoded steganography images; picks real photos cross-platform (`file_selector`), supports preview and optional caption, tap-to-zoom lightbox, encrypted upload to `/api/media`, and auto-syncs into **Media > Images**.
- **Organized Media Hub (`Images | MP4 | MP3 | Links`)** — Automatically indexes shared photos, videos, audio tracks (with inline play/pause toggle), and `https://` links sent in chats.
- **Message Forwarding** — Searchable multi-recipient forwarding dialog preserving attribution (`Forwarded from ...`).
- **Stickers and Privacy-Proxied GIF Search** — Server-proxied GIF catalog (`/api/gifs/search`) and sticker packs (`/api/stickers/packs`) with zero client tracking.

---

# Hidden Features

| Feature | How It Works |
| :--- | :--- |
| **Dual-Key Hidden Vault and Decoy PIN** | Type **`/vault`** in search to set your one-time 4-digit PIN (stored strictly as a domain-separated SHA-256 hash). Your real PIN derives an isolated 256-bit vault key; entering **`0000`** opens a harmless **decoy inbox** derived from a separate key. |
| **Instant Panic Lock (`Ctrl+Shift+L`)** | Press **`Ctrl+Shift+L`** (`Cmd+Shift+L` on macOS) or tap Panic Lock in Settings to instantly lock the vault, wipe the active vault key from memory, and shield every chat. |
| **Anti-Screenshot Lifecycle Privacy Blur** | Automatically blurs the entire UI when the app moves to the background or app switcher (`WidgetsBindingObserver`), with a clean frosted overlay. |
| **Encrypted LSB Image Steganography** | Hide authenticated encrypted text messages inside the **RGB least-significant bits** of an image (`TCST` magic header, length prefix, and HMAC-SHA256 envelope) — completely separate from regular photo uploads. Rejects wrong passphrases and tampered pixels. |
| **Silent and Scheduled Delivery Engine** | Queue messages to send silently (no notification chime) or at a future time. A background **Tokio dispatcher** (`server/src/scheduled.rs`) promotes due messages into live chat and WebSocket events, with client-side timer fallback when offline. |

---

# Use Cases

| Scenario | How TonyChart Helps |
| :--- | :--- |
| **Private Personal Messaging** | No phone number required; share a `TC-XXXX-XXXX` code or Contact QR instead. |
| **Temporary Event / Team Handoffs** | Share a `24h` / `1-use` encrypted snapshot link — automatically returns `410 Gone` once read or expired. |
| **High-Privacy Devices** | Use the `/vault` hidden partition, `0000` decoy PIN, `Ctrl+Shift+L` instant panic lock, and auto privacy blur. |
| **Cross-Device Workflows** | Sign in on Android with Google, then link your Linux, Windows, or macOS desktop in seconds via 60-second QR pairing. |
| **Stealth Notes and Reminders** | Embed encrypted payloads inside images with `StegoService` or queue silent scheduled reminders. |

---

# Architecture

```mermaid
flowchart LR
    subgraph Client ["Flutter Client (app/)"]
        UI["Liquid-Glass UI\n(Desktop 3-Pane / Mobile Edge-to-Edge)"]
        VM["AppViewModel (MVVM)"]
        E2EE["E2eeService & StegoService\n(Snapshots, Vault KDF, LSB Codec)"]
        FB["FirebaseAuthService\n(Google Sign-In v7 & Email)"]
        API["TonyChartApiClient\n(HTTP + WebSocket)"]
    end

    subgraph Crypto ["Rust Crypto Core (crypto_core/)"]
        X3DH["X25519 / Ed25519 & X3DH"]
        DR["Double Ratchet & Sender Keys"]
        AEAD["XChaCha20-Poly1305 Backups\n& Argon2 Dual-PIN Vault KDF"]
    end

    subgraph Backend ["Rust Relay Server (server/)"]
        AX["Axum + Tokio HTTP/WS"]
        DB["SQLite (Dev) / Postgres + Redis (Prod)"]
        DISP["Scheduled Delivery Dispatcher"]
        SHARE["Shares, Encrypted Media\n& GIF Privacy Proxy"]
    end

    UI --> VM
    VM --> E2EE
    VM --> FB
    VM --> API
    E2EE -. "FRB-ready contract" .-> Crypto
    API <--> AX
    AX --> DB
    AX --> DISP
    AX --> SHARE
```

---

# Security Model

- **Zero-Knowledge Snapshot Sharing**: Encryption keys live strictly in the URL fragment (`#key=...`), which browsers never transmit in HTTP requests.
- **No Plaintext Vault PINs**: Vault PINs are hashed with domain separation (`tonychart-vault-v1`) and verified using constant-time comparison; real and decoy partitions derive distinct 256-bit keys.
- **Authenticated Encryption**: Client envelopes (`nonce || ciphertext || HMAC-SHA256 tag`) and Rust `crypto_core/` (`XChaCha20-Poly1305`) strictly reject wrong keys or single-bit tampering.
- **Least-Privilege Relay**: The Rust server stores only opaque ciphertext envelopes, hashed secrets (`Argon2`), expiring share metadata, and encrypted media blobs.
- **Privacy-Proxied GIF Search**: Queries route through `/api/gifs/search` instead of exposing user IP addresses or User-Agents to third-party ad networks.

---

# Repository Structure

```text
tonychart/
├── app/                   # Cross-platform Flutter client (Android, iOS, Linux, Windows, macOS)
│   ├── assets/            # Logo and transparent theme-aware line-art watermarks
│   ├── lib/
│   │   ├── data/          # API client, Firebase Auth, E2EE, Stego, and repositories
│   │   ├── domain/        # Clean immutable models (ChatThread, ChatMessage, MediaItem)
│   │   └── ui/            # Liquid-glass design system, shell, and feature screens
│   └── test/              # 17 unit and widget regression tests
├── crypto_core/           # Shared Rust E2EE crate (X3DH, Double Ratchet, Sender Keys, Vault KDF)
├── server/                # Rust Axum + Tokio relay, auth, QR pairing, shares, media, and scheduler
│   ├── src/               # Modular REST + WebSocket handlers and background dispatcher
│   └── tests/             # End-to-end API integration tests
└── docs/                  # Architecture spec, roadmap, and README screenshot assets
```

---

# Getting Started

## Prerequisites
- **Flutter** `3.27+` / Dart `3.13+`
- **Rust** `1.80+` and Cargo (`~/.cargo/bin`)
- Optional: **Firebase project** (`flutterfire configure`) for real Google Sign-In on Android, iOS, and macOS

## 1. Test the Rust E2EE Core
```bash
cd crypto_core
cargo test
```

## 2. Run the Rust Backend Server
```bash
cd server
cargo test
cargo run        # listens on http://127.0.0.1:8080 (zero-Docker SQLite dev mode)
```

## 3. Run the Flutter Client
```bash
cd app
flutter pub get
flutter test
flutter run -d linux   # or android / ios / macos / windows
```

---

# Cross-Platform Builds

| Platform | Command | Output |
| :--- | :--- | :--- |
| **Android APK** | `cd app && flutter build apk --debug` | `build/app/outputs/flutter-apk/app-debug.apk` |
| **Linux Executable** | `cd app && flutter build linux --release` | `build/linux/x64/release/bundle/tonychart` |
| **Windows `.exe`** | `cd app && flutter build windows --release` *(on Windows)* | `build/windows/x64/runner/Release/tonychart.exe` |
| **macOS `.app`** | `cd app && flutter build macos --release` *(on macOS)* | `build/macos/Build/Products/Release/tonychart.app` |
| **iOS `.ipa`** | `cd app && flutter build ipa` *(on macOS)* | `build/ios/ipa/*.ipa` |

---

# Verification Summary

- **`crypto_core/`** — `cargo test`: **4/4 passed** (X3DH and Double Ratchet, Sender Keys, snapshot AEAD, dual-PIN vault KDF)
- **`server/`** — `cargo test`: **4/4 passed** (health, auth/profile/QR pairing, shares/max-uses/revocation/media/GIF proxy, scheduled silent delivery)
- **`app/`** — `flutter analyze --fatal-infos`: **0 issues** &nbsp;&middot;&nbsp; `flutter test`: **17/17 passed**

---

# Roadmap

- [x] **Phase 1** — Adaptive liquid-glass UI shell, themes, mascot watermark, top waves, and interactions
- [x] **Phase 2** — Rust Axum + Tokio backend, auth, profile, and live 60s QR device pairing
- [x] **Phase 3** — Shared Rust E2EE `crypto_core/` and dynamic dark/light backdrops
- [x] **Phase 4** — Expiring shares and `#key=` snapshots, encrypted media API, GIF proxy, `Media` hub, and native photo uploads
- [x] **Phase 5** — Dual-key hashed vault, `Ctrl+Shift+L` panic lock, auto privacy blur, scheduled/silent engine, and encrypted LSB steganography
- [x] **v0.6.x** — Real Firebase Auth and Google Sign-In, clean zero-demo launch, full-fit mobile layout, unique `TC-XXXX-XXXX` IDs, 3-tab `Add` QR hub and live scanner, editable profile photo, and pinch-to-zoom avatars

---

<div align="center">

Built by **Tony-chopper1** &nbsp;&middot;&nbsp; *Secure, glassy, and unapologetically private.*

</div>
