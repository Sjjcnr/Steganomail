# Steganomail for Android (`android_app`)

Android companion to the Python desktop **Steganomail** suite, built with **Flutter** for the dark Cyber-Vault UI and a **Kotlin** cryptographic and media engine that uses the same payload format and PRNG sequence as `stego_helper.py` (files created on either platform decode on the other).

## Download
- Latest APK: [Steganomail v2.2.1 Release](https://github.com/Sjjcnr/Steganomail/releases/tag/v2.2.1) (`Steganomail-v2.2.1.apk`, multi-ABI build)
- Requirements: Android 6.0+ (`minSdk 23`, `targetSdk 34`, `compileSdk 34`)
- Note: Signed with the default debug signing key, so Android will prompt to allow installation from unknown sources. The larger APK size is due to unminified multi-ABI packaging including BouncyCastle.

## Architecture
| Layer | Implementation | Purpose |
|---|---|---|
| **UI** | Flutter (`lib/main.dart`, `lib/theme.dart`, `lib/widgets/vault_components.dart`) | 4-tab OLED Cyber-Vault dark UI: Symmetric, Asymmetric, RSA Keys, Guide |
| **Bridge** | `MainActivity.kt` + `lib/stego_bridge.dart` | Method channel on a background executor, SAF file pick/save, `FileProvider` sharing (zero `INTERNET` permission) |
| **Crypto** | `CryptoEngine.kt` (BouncyCastle `1.78.1`, explicit provider) | PBKDF2-HMAC-SHA256 (100k), AES-256-GCM, RSA-2048 OAEP (SHA-256 / MGF1-SHA-256), PKCS#8 plain & encrypted PEM |
| **PRNG** | `PythonRandom.kt` | Exact CPython 3.11 MT19937 `init_by_array` + `random.sample()` (pool and HashSet branches) |
| **PNG Codec** | `PngCodec.kt` (`ar.com.hjg:pngj:2.1.0`) | Lossless non-premultiplied 8-bit RGBA read/write (avoids `BitmapFactory` alpha premultiplication altering LSBs) |
| **WAV Codec** | `WavCodec.kt` | Parses RIFF/WAVE chunks and modifies only PCM `data` chunk bytes |

## Features
- **Symmetric Vault:** AES-256-GCM hide/extract for PNG and PCM WAV with live image thumbnails, real-time UTF-8 capacity meter, CSPRNG password generator, and `InvalidTag` tamper detection.
- **Asymmetric Vault:** Hybrid RSA-2048 OAEP + AES-256-GCM hide/extract with PEM slot validation (`PRIVATE_KEY_IN_PUBLIC_SLOT`, `PUBLIC_KEY_IN_PRIVATE_SLOT`, passphrase checks).
- **RSA Key Manager:** Generate 2048-bit keypairs (plain or passphrase-encrypted PKCS#8), then save or share `_public.pem` and `_private.pem`.
- **100% Offline & Lossless Sharing:** Release manifest requests no `INTERNET` permission. Tapping `Share File` on encoded PNG/WAV carriers opens a pre-share lossless channel warning before launching Android's `ACTION_SEND` chooser.

### v2.2.1 Changes
- Tightened Guide tab and README wording for strict technical accuracy:
  - Replaced `"byte-for-byte"` parity claims with accurate desktop payload-format compatibility (random salts/nonces, PNGJ vs. Pillow zlib streams, and preserved WAV RIFF chunks mean container bytes differ even though payloads decode across platforms).
  - Updated tamper-detection copy to clarify verification runs on decode, covers embedded header/payload slots only (not unused carrier pixels/samples), and may report `INVALID_STEGO_STRUCTURE`, `RSA_DECRYPT_FAILED`, or `InvalidTag`.
  - Updated PNG handling copy to accurately describe Android `BitmapFactory`'s default alpha premultiplication rather than calling it a bug.
  - Clarified attaching files in email (not pasting inline) and using Google Drive (not Google Photos).

### v2.2.0 Changes
- Updated launcher and in-app app icon to the blue envelope-and-key emblem.
- Removed the `Send SMTP` button, dialog, `SmtpSender.kt`, and `android.permission.INTERNET` from the release manifest so the Android app is fully offline.
- Added an inline lossless transfer reminder on the result card and a `Share Losslessly?` confirmation dialog before sharing stego PNG/WAV files (`.pem` keys remain plain text and open the share sheet directly).
- Added a `.pem` key sharing guide card in the Guide tab.
- Deduplicated trailing `_stego` suffixes when generating output filenames (prevents `_stego_stego` when re-encoding).

### v2.1.0 Design Notes
- **OLED Cyber-Vault Palette & Typography:** 4-tier dark surface elevation (`#070B14`, `#0C1220`, `#111827`, `#162033`) with subtle hairline borders, WCAG-verified button foregrounds (`#04131A` on cyan/amber, `#03150E` on emerald, `#FFFFFF` on violet), and offline-safe system sans + tabular monospace fonts.
- **Refined Controls & Layout:** Reusable components in `lib/widgets/vault_components.dart`, full-width secret/passphrase fields with `Gen Strong`/`Copy` action rows and visibility tooltips, animated capacity meter with icon+text overflow alerts, structured PEM preview & `LOCKED` key cards, `try/catch` + SnackBar error feedback on all save/share handlers, >=48dp touch targets, and reduced-motion support (keeping the bottom status strip removed).

## Build & Verify
```bash
flutter pub get
flutter analyze
flutter test
cd android && ./gradlew :app:testDebugUnitTest
flutter build apk --release
```

The release APK is written to `build/app/outputs/flutter-apk/app-release.apk`.

To also run the bidirectional Kotlin ↔ Python golden-vector test in `CrossVerifyTest.kt`, set the `STEGO_VECTORS_DIR` environment variable to a directory containing vectors generated by `stego_helper.py` before running `./gradlew :app:testDebugUnitTest`. Without `STEGO_VECTORS_DIR`, the self-contained crypto, tamper-detection, PEM-validation, and capacity tests still run.

## Transfer Note
Use lossless transfer methods (email attachment — attach as file, Google Drive rather than Google Photos, Dropbox, Telegram *Send as File*, WhatsApp *Send as Document*, USB / Quick Share). Messaging apps that re-compress photos or convert audio to MP3/M4A will break verification. `.pem` key files are plain base64 text and are unaffected by media compression, though they should still be shared as files (never share `*_private.pem` over messaging apps).
