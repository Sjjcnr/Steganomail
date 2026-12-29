# Steganomail for Android (`android_app`)

Native-engine **Flutter + Kotlin/BouncyCastle** Android companion to the Python desktop **Steganomail** suite, featuring 100% bit-for-bit cross-platform compatibility.

## Tech Stack
- **UI:** Flutter (Dark Cyber-Vault / SecOps theme)
- **Cryptography:** Kotlin + BouncyCastle (`bcprov-jdk18on` & `bcpkix-jdk18on`) — PBKDF2-HMAC-SHA256 (100k rounds), AES-256-GCM AEAD, RSA-2048 OAEP (SHA-256 / MGF1-SHA-256), and OpenSSL/Python-compatible PKCS#8 encrypted PEM keys
- **PRNG Scattering:** Exact CPython 3.11 MT19937 `random.Random(int.from_bytes(sha256(seed), 'big')).sample(...)` port (`PythonRandom.kt`)
- **Lossless Media:** Pure non-premultiplied RGBA PNG via PNGJ (`PngCodec.kt`) + raw RIFF/WAVE PCM chunk codec (`WavCodec.kt`)
- **Delivery:** Android SAF file pick/save, `FileProvider` lossless share sheet, and built-in SMTP over SSL (465) / STARTTLS (587)

## Build & Verify
```bash
flutter pub get
flutter analyze
flutter test
cd android && ./gradlew :app:testDebugUnitTest
flutter build apk --release
```
