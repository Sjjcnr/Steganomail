# Steganomail

[![Python 3.10+](https://img.shields.io/badge/python-3.10+-blue.svg)](https://www.python.org/)
[![Android](https://img.shields.io/badge/Android-Flutter%20%2B%20Kotlin-0EA5E9.svg)](#android-app)
[![Tests: 33 pytest](https://img.shields.io/badge/pytest-33%20tests-brightgreen.svg)](#running-tests)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

**Steganomail** encrypts text messages with **AES-256-GCM** (symmetric or hybrid **RSA-2048 OAEP**) and hides the resulting bytes inside **lossless PNG images** or **uncompressed PCM WAV audio** using key-seeded pseudo-random LSB embedding.

It includes both a **Python desktop app** (CustomTkinter dark UI) and a **native-engine Android app** ([`android_app/`](android_app/README.md)) that share the exact same wire format and PRNG sequence, so files encoded on one platform decode on the other.

## Downloads
- **Android APK:** [Steganomail v2.2.1 Release](https://github.com/Sjjcnr/Steganomail/releases/tag/v2.2.1) (`Steganomail-v2.2.1.apk`, Android 6.0+ / `minSdk 23`, `targetSdk 34`)
- Note: The Android release APK is signed with the default debug signing key, so Android will prompt to allow installs from unknown sources.

## How It Works

### Cryptography
- **Symmetric Mode:** Derives a 32-byte key from the user password with **PBKDF2-HMAC-SHA256** (100,000 iterations, random 16-byte salt), then encrypts the UTF-8 plaintext with **AES-256-GCM** (random 12-byte nonce, 16-byte authentication tag). Stored payload format: `salt (16B) || nonce (12B) || ciphertext || tag (16B)`.
- **Asymmetric Mode (Hybrid):** Generates a random 32-byte AES session key, encrypts the message with AES-256-GCM (`nonce (12B) || ciphertext || tag (16B)`), and wraps the session key with **RSA-2048 OAEP** (SHA-256, MGF1-SHA-256, empty label).
- **Private Key Storage:** RSA private keys are saved as PKCS#8 PEM files, optionally encrypted with a passphrase (`BestAvailableEncryption` in Python / PBES2 AES-256-CBC in Android).

### LSB Embedding Layout
- **Symmetric:** 32-bit big-endian payload length stored sequentially in LSB slots `0..31`, followed by payload bits scattered across remaining slots using Python's `random.Random(int.from_bytes(sha256(stego_seed), 'big')).sample(...)` where `stego_seed = PBKDF2(password, b"stego_salt")`.
- **Asymmetric:** 256-byte RSA-encrypted session key stored sequentially in slots `0..2047`, 32-bit big-endian AES payload length in slots `2048..2079`, and AES payload bits scattered across slots `2080..end` using `session_key` as the PRNG seed.

> **Security & Format Limitations:** Scattering the payload avoids purely sequential payload embedding, though the length header (and RSA key block in asymmetric mode) remain sequential, and LSB steganography in general does not guarantee invisibility against targeted statistical steganalysis. Always use strong passwords and passphrases.

### Tamper Detection
Because payloads use **AES-GCM** authenticated encryption, using the wrong password or altering any embedded header or payload bit (for example via re-encoding or compression) fails verification (`INVALID_STEGO_STRUCTURE`, `RSA_DECRYPT_FAILED`, or `InvalidTag`) instead of returning corrupted text. Unused carrier pixels or samples outside the embedded slots are not covered by the tag.

## Desktop App (Python)

### Setup
```bash
git clone https://github.com/Sjjcnr/Steganomail.git
cd Steganomail
pip install pillow cryptography customtkinter pytest
```

### Run
```bash
python steganomail_app.py
# or
python "(S)+(A).py"
```

### Desktop Features
- Four sidebar views: **Symmetric Vault**, **Asymmetric Vault**, **RSA Key Manager**, and **Lossless Guide**
- Live image thumbnail preview and real-time capacity telemetry bar
- Passphrase generator, show/hide toggles, copy-to-clipboard, and Pillow buffer conversion (`tobytes()` / `frombytes()`) with atomic temp-file replacement when overwriting a cover file
- Helper function `send_stego_email(...)` in `stego_helper.py` for SMTP SSL (port 465) / STARTTLS (port 587) attachments

### Running Tests
```bash
python -m pytest tests/ -v
```
The `tests/` directory contains **33 pytest test cases** covering key validation, AES-GCM and RSA hybrid roundtrips, wrong passwords/passphrases, bit-flip tampering (`InvalidTag`), capacity overflow (`CAPACITY_ERROR`), and PNG/WAV embedding.

## Android App
See [`android_app/README.md`](android_app/README.md) for full Android details and build steps.

- **Stack:** Flutter UI + native Kotlin engine using BouncyCastle (`bcprov-jdk18on` / `bcpkix-jdk18on`), PNGJ (non-premultiplied RGBA PNG decoding/encoding), a raw RIFF/WAVE PCM chunk codec, and a CPython 3.11-compatible MT19937 `random.sample()` port (`PythonRandom.kt`).
- **Features:** Symmetric Vault, Asymmetric Vault, RSA-2048 Key Manager, Lossless Guide, SAF file pick/save, and lossless `FileProvider` share sheet with a pre-share lossless channel warning dialog. Zero `INTERNET` permission in the Android release manifest (100% offline/air-gapped).
- **UI (v2.2.0):** Updated envelope-and-key app logo, removed built-in Android SMTP sending in favor of system share with lossless guidance, deduplicated trailing `_stego` suffixes on re-encoded filenames, and added `.pem` key sharing guidance. Built on the 4-tier OLED Cyber-Vault dark interface (`#070B14` canvas, hairline borders, WCAG-verified button foregrounds, offline-safe system sans + tabular monospace typography, >=48dp touch targets).
- **Interoperability:** `CrossVerifyTest.kt` verifies bidirectional PNG (including translucent RGBA), RGB PNG, PCM WAV, plain/encrypted PKCS#8 PEM, and PRNG vector parity against `stego_helper.py`.

## Lossless Transfer Warning
To preserve hidden LSBs, share stego files **without compression**:
- **Safe:** Email attachments (Gmail, Outlook, ProtonMail — attach as file, do not paste inline), Google Drive (not Google Photos), Dropbox, Telegram (*Send as File*), WhatsApp (*Send as Document*), USB / Quick Share.
- **Avoid:** Normal WhatsApp / Instagram / Messenger photo or audio sends, screenshots, JPEG/WebP conversion, or MP3/M4A audio re-encoding.
- **Note on `.pem` keys:** RSA key files are plain base64 ASCII text, so image/audio compression does not alter them. Attach them as `.pem` files rather than pasting raw text into chat apps that re-wrap lines. Share only `*_public.pem` openly (verify authenticity out-of-band), and never send `*_private.pem` through messaging apps or untrusted channels.

## License
Distributed under the MIT License. See [`LICENSE`](LICENSE).
