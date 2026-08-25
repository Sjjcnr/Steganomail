# Steganomail 🔐

[![Python 3.x](https://img.shields.io/badge/python-3.10+-blue.svg)](https://www.python.org/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Tests: Pytest](https://img.shields.io/badge/tests-33%20passed-brightgreen.svg)](https://docs.pytest.org/)
[![Theme: Cyber--Vault](https://img.shields.io/badge/UI-SecOps%20Dark%20Vault-0EA5E9.svg)](https://github.com/TomSchimansky/CustomTkinter)

**Steganomail** is a secure, high-performance hybrid cryptosystem and LSB (Least Significant Bit) steganography suite built in Python. It enables users to encrypt and conceal confidential text messages inside cover media—both **PNG images** and **WAV audio files**—leveraging state-of-the-art cryptographic algorithms, steganalysis-resistant random scattering, live capacity telemetry, and a sleek **Dark "Cyber-Vault / SecOps"** dashboard.

---

## 🚀 Key Features

### 1. Hybrid Cryptography (AES-256-GCM & RSA-2048)
* **Symmetric Mode**: Payloads are encrypted using **AES-256-GCM** (Galois/Counter Mode). A cryptographically secure 16-byte random salt is generated for PBKDF2 key derivation along with a unique 12-byte initialization vector (IV/nonce) for every run.
* **Asymmetric Mode**: Employs an RSA hybrid cryptosystem. A random 32-byte AES session key is generated, encrypted with **2048-bit RSA (OAEP padding with SHA-256)**, and hidden in the medium. The payload is then encrypted with the session key using AES-GCM.
* **Passphrase-Protected Keys**: Private key PEM files are serialized with PKCS#8 password-based encryption (`BestAvailableEncryption`), ensuring stolen keys remain secure.

### 2. Random Scattering LSB Steganography
* Rather than hiding bits sequentially from the first pixel/sample (which is highly vulnerable to Chi-Square statistical steganalysis), Steganomail uses a **seeded Pseudo-Random Number Generator (PRNG)**.
* Pixel and sample indices are sampled pseudo-randomly using `random.sample()` with the derived cryptographic key as the seed, scattering message bits across the cover medium.

### 3. Active Tampering & Integrity Verification
* Thanks to the authenticated encryption of **AES-GCM**, the application verifies the cryptographic tag upon extraction. If an attacker or lossy compression modifies even a single pixel or audio bit in transit, the app catches it immediately, displaying an `InvalidTag` warning instead of revealing corrupted or garbage data.

### 4. 🌌 Dark "Cyber-Vault / SecOps" Modern Dashboard
* Unified single-window application powered by **CustomTkinter** with a dark obsidian palette (`#0B0F19`), responsive sidebar navigation, glowing telemetry badges (`● AES-256-GCM`, `● RSA-OAEP`, `● PRNG Seeded`), and segmented media toggles.
* **Live Carrier Thumbnail Preview**: Renders instant live image thumbnails of loaded cover and stego files.
* **Real-Time Capacity Telemetry**: Visual progress bar calculating bytes required vs carrier maximum capacity with dynamic status badges.
* **Ergonomic Tools**: Built-in high-entropy passphrase generator (`🎲 Gen`), visibility toggles (`👁️`), and one-click `📋 Copy to Clipboard`.

### 5. 🧪 Comprehensive Automated Test Suite (`pytest`)
* 33 automated unit and integration tests covering AES-GCM AEAD, RSA hybrid roundtrips, PRNG scattering, bit manipulation, active tampering detection, and capacity boundary errors.

### 6. Sub-Second C-Level Performance & Atomic Replacement
* Data flattening and image construction bypass slow Python loops entirely by leveraging Pillow's compiled C-level methods (`img.tobytes()` and `Image.frombytes()`). Full HD (1920x1080) image embedding takes **under 0.2 seconds**.
* Atomic same-file replacement prevents OS file lock contentions and corruptions.

---

## 📊 System Architecture

```
[ Plaintext Message ]
         │
         ▼
 ┌───────────────┐        ┌───────────────┐
 │  AES-256-GCM  │◄───────┤  Session Key  ├──────────────┐
 │  Encryption   │        └───────┬───────┘              │
 └───────┬───────┘                ▼                      ▼
         │                 ┌───────────────┐     ┌───────────────┐
         ▼                 │   RSA-2048    │     │ PRNG Seed for │
   [ Ciphertext ]          │  Encryption   │     │  Scattering   │
         │                 └───────┬───────┘     └───────┬───────┘
         │                         │                     │
         ▼                         ▼                     ▼
 ┌───────────────────────────────────────────────────────────────┐
 │                 LSB Random Embedding Engine                   │
 │     [ RSA Session Key (Sequential) + Scattered Payload ]      │
 │                     + AES-GCM Auth Tag                        │
 └───────────────────────────────┬───────────────────────────────┘
                                 ▼
                     [ Stego PNG / Stego WAV ]
```

---

## 🛠️ Installation & Setup

1. **Clone the Repository**:
   ```bash
   git clone https://github.com/Sjjcnr/Steganomail.git
   cd Steganomail
   ```

2. **Install Dependencies**:
   ```bash
   pip install pillow cryptography customtkinter pytest
   ```

---

## 🖥️ Usage

### Run the Main Dashboard
```bash
python steganomail_app.py
# or
python "(S)+(A).py"
```

### 🔒 Symmetric Mode (AES-256-GCM)
1. Navigate to **Symmetric Vault** in the sidebar.
2. Select **PNG Image** or **WAV Audio**.
3. **Encode**: Enter your secret message, set/generate a password, select your cover file, and click **🚀 Encrypt & Scatter Embed**.
4. **Decode**: Select the stego file, enter the password, and click **🔓 Extract & Verify Tag**.

### 🔑 Asymmetric Mode (Hybrid RSA-2048 + AES)
1. Navigate to **RSA Key Manager** to generate a 2048-bit keypair (protect the private key with a passphrase).
2. Navigate to **Asymmetric Vault**:
   - **Encode**: Load the recipient's **Public Key** (`_public.pem`), select a cover file, and click **🚀 Hybrid Encrypt & Embed**.
   - **Decode**: Select the stego file, load your **Private Key** (`_private.pem`), enter the passphrase, and click **🔓 Extract & Decrypt with Private Key**.

---

## 🧪 Running Automated Tests

Run the complete test suite with `pytest`:
```bash
python -m pytest tests/ -v
```

All 33 test cases cover:
* Cryptographic roundtrips & wrong password rejection.
* Image & audio LSB embedding and extraction.
* Active bit-flip tampering detection (`InvalidTag`).
* Carrier capacity bounds & overflow handling (`CAPACITY_ERROR`).
* RSA key passphrase protections and PEM format validations.

---

## 📄 License
Distributed under the MIT License. See `LICENSE` for more information.
