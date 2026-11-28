<div align="center">

# CyberVault

**A local-first macOS password vault with a cyberpunk SwiftUI interface.**

Every entry is encrypted at rest with AES-256-GCM behind a PBKDF2-derived key. Nothing ever touches a network: no accounts, no sync, no telemetry.

[![CI](https://github.com/JackB2003/cybervault-macos/actions/workflows/ci.yml/badge.svg)](https://github.com/JackB2003/cybervault-macos/actions/workflows/ci.yml)
![macOS 13+](https://img.shields.io/badge/macOS-13%2B-black)
![Swift 5.9](https://img.shields.io/badge/swift-5.9-F05138)
![Dependencies: none](https://img.shields.io/badge/dependencies-none-2ea44f)
![License: MIT](https://img.shields.io/badge/license-MIT-blue)

</div>

> **Read [SECURITY.md](SECURITY.md) before trusting this with anything important.** CyberVault is a personal project built on Apple's standard cryptography. It has not had an independent audit.

## Features

- Master-password-protected vault, unlocked inside the app
- Add, edit and delete entries (name, URL, username, password, notes), with search
- Auto-lock after 5 minutes of inactivity
- One-click copy for usernames, URLs and passwords; the clipboard clears itself after 30 seconds
- Encrypted backup export and import (`.cvvault`) for moving a vault between installs
- CSV import and export for moving to or from other password managers (with a warning before writing plain text)
- No dependencies. Pure Swift Package Manager, Apple frameworks only

## Security model

| | |
| --- | --- |
| Encryption | AES-256-GCM through CryptoKit |
| Key derivation | PBKDF2-HMAC-SHA256, 600,000 iterations, random 16-byte salt |
| Stored on disk | Salt and sealed ciphertext in `~/Library/Application Support/CyberVault/vault.dat` (folder `0700`, file `0600`). The master password is never stored |
| Network | None |

The whole vault is sealed as one blob, so every change re-encrypts and atomically rewrites the file. **CSV export writes passwords in plain text.** The app asks for confirmation first and creates the file readable only by you; delete it once you are done. The full list of protections and limits is in [SECURITY.md](SECURITY.md).

## Requirements

- macOS 13 (Ventura) or later
- Swift 5.9 or later (Xcode 15+, or the Swift toolchain from the Command Line Tools)

## Build and run

```bash
git clone https://github.com/JackB2003/cybervault-macos.git
cd cybervault-macos

swift run          # run from source
swift test         # run the tests
./Scripts/build_app.sh && open CyberVault.app   # build a standalone app
```

The build script produces an **ad-hoc signed** app (not notarized), so macOS Gatekeeper warns the first time. Right-click the app and choose **Open**, or run `xattr -dr com.apple.quarantine CyberVault.app`. Build it yourself rather than running a binary from someone else.

## Import and export

Available from the sidebar header once the vault is unlocked.

| Action | What it does |
| --- | --- |
| Export, Encrypted Backup | Saves the encrypted vault as a `.cvvault` file. Import it into another CyberVault with the same master password |
| Export, CSV | Plain-text `name,url,username,password,notes`, after a warning |
| Import, Encrypted Backup | Pick a `.cvvault` file and enter its master password. Entries are added to your vault |
| Import, CSV | Common header names are recognized (`name`/`title`, `url`/`website`/`login_uri`, `username`/`login_username`/`email`, `password`/`login_password`, `notes`/`note`/`extra`). Every row becomes a new entry |

## Project structure

```
Sources/CyberVault/
  Crypto/        AES-GCM and PBKDF2 key derivation (VaultCrypto)
  Models/        Vault, PasswordEntry
  Services/      VaultStore (persistence), CSVParser, ClipboardService
  Views/         SwiftUI screens: setup, unlock, list, entry detail and edit
  Views/Theme/   The cyberpunk theme
Tests/CyberVaultTests/   crypto round trip, wrong-password path, CSV parsing
```

To regenerate the app icon from `Scripts/make_icon.swift`: `swift Scripts/make_icon.swift`, resize `icon_1024.png` into `AppIcon.iconset/`, then `iconutil -c icns AppIcon.iconset`.

## License

[MIT](LICENSE)
