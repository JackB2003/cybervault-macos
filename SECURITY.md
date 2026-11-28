# Security

## Reporting a problem

Please use GitHub's **Report a vulnerability** option on the Security tab of this repository (private reporting) instead of a public issue.

## What CyberVault protects against

CyberVault is a local-first password manager. It is built to protect your vault **file** if someone gets a copy of it (a stolen laptop, a backup, a synced folder).

| Piece | Choice |
| --- | --- |
| Encryption | AES-256-GCM (Apple CryptoKit), authenticated, one random nonce per seal |
| Key derivation | PBKDF2-HMAC-SHA256, 600,000 iterations, random 16-byte salt per vault (Apple CommonCrypto) |
| Master password | Never written to disk. Only the salt is stored next to the ciphertext |
| Network | None. The app makes no network connections and has no accounts, sync or telemetry |
| Dependencies | None. Only Apple frameworks |
| Vault file | `~/Library/Application Support/CyberVault/vault.dat`, folder `0700`, file `0600` |
| Hidden passwords | Show as a fixed-length mask, so the length is not revealed |
| Idle lock | Locks and clears entries from memory after 5 minutes without activity |
| Clipboard | Cleared 30 seconds after copying (only if nothing else was copied since) and marked so clipboard-history apps skip it |
| Plain-text export | Needs an explicit confirmation, and the CSV file is created readable by you only |

## What it does not protect against

Please read this before trusting it with anything important.

- **A weak master password.** Anyone with a copy of the file can try passwords offline. 600,000 PBKDF2 iterations slow this down; they do not stop it. Use a long passphrase.
- **There is no recovery.** Forget the master password and the vault cannot be opened. That is the point.
- **Malware or someone using your unlocked Mac.** While unlocked, decrypted entries and the key are in memory. There is no memory zeroing, and no protection against screen capture, keyloggers or memory inspection.
- **Plain-text CSV exports** contain every password unencrypted. Delete them when you are done.
- **No sync or multi-device support,** by design.
- **Unsigned, unnotarized app.** The build script ad-hoc signs the app. Build it yourself from source rather than running a binary from someone else.
- **This has not had an independent security audit.** It uses standard primitives from Apple's frameworks rather than custom cryptography, but it is a personal project. For credentials that matter, a mature, audited password manager is a safer choice.

## Known limitations being tracked

- Write errors when saving an entry are not shown to the user.
- The app does not lock on sleep or screen lock, only on the idle timer.
- There is no limit on unlock attempts in the UI (the cost of each attempt is the PBKDF2 derivation).
