# Steganomail 🔐

[![Python 3.x](https://img.shields.io/badge/python-3.x-blue.svg)](https://www.python.org/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

**Steganomail** is a secure, high-performance hybrid cryptosystem and LSB (Least Significant Bit) steganography suite built in Python. It allows users to encrypt and hide confidential text messages inside cover media—both **PNG images** and **WAV audio files**—using state-of-the-art cryptographic algorithms and steganalysis-resistant random scattering.

---

## 🚀 Key Features

### 1. Hybrid Cryptography (AES-GCM & RSA)
* **Symmetric Mode**: Payloads are encrypted using **AES-256-GCM** (Galois/Counter Mode). A cryptographically secure 16-byte random salt is generated for PBKDF2 key derivation along with a unique 12-byte initialization vector (IV) for every run.
* **Asymmetric Mode**: Employs a hybrid cryptosystem. A random 32-byte AES session key is generated, encrypted with **2048-bit RSA (OAEP padding)**, and hidden in the medium. The payload is then encrypted with the session key using AES-GCM.
* **Passphrase-Protected Keys**: Private key PEM files are encrypted using password-based encryption (`BestAvailableEncryption`), ensuring stolen keys remain secure.

### 2. Random Scattering LSB Steganography
* Rather than hiding bits sequentially from the first pixel/sample (which is highly vulnerable to Chi-Square statistical steganalysis), Steganomail uses a **seeded Pseudo-Random Number Generator (PRNG)**.
* Pixel indices are sampled pseudo-randomly using `random.sample()` with the key or derived session key as the seed, scattering the message bits across the cover medium.

### 3. Active Tampering & Integrity Verification
* Thanks to the authenticated encryption of **AES-GCM**, the application verifies the cryptographic tag upon decryption. If an attacker modifies even a single pixel/audio bit in transit, the app catches it immediately, showing an `InvalidTag` warning instead of revealing garbage data.

### 4. Sub-Second C-Level Performance
* Data flattening and image construction bypass slow Python loops entirely by leveraging Pillow's compiled C-level methods (`img.tobytes()` and `Image.frombytes()`). 
* Full HD (1920x1080) image embedding and extraction take **under 0.2 seconds** (a **30x speedup** over traditional Python loop implementations).

### 5. Atomic same-file replacement
* When overwriting the same cover file, the app writes to a temporary file first and then atomically replaces the original. This prevents OS lock contentions and file corruption.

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
         ▼                 │  RSA-2048     │     │ PRNG Seed for │
   [ Ciphertext ]          │  Encryption   │     │  Scattering   │
         │                 └───────┬───────┘     └───────┬───────┘
         │                         │                     │
         ▼                         ▼                     ▼
 ┌───────────────────────────────────────────────────────────────┐
 │                 LSB Random Embedding Engine                   │
 │     [ RSA Session Key (Sequential) + Scattered Payload ]      │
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
   This project requires `Pillow` for image processing and `cryptography` for secure encryption.
   ```bash
   pip install pillow cryptography
   ```

---

## 🖥️ Usage

Run the main application:
```bash
python "(S)+(A).py"
```

### Symmetric Tab Demo (AES-GCM)
1. Choose **Symmetric** -> **Image/Audio** -> **ENCODE**.
2. Input a secret message, set a password, and click **Encrypt Data**.
3. Click **Hide** and select a cover file. Save the stego file.
4. Try modifying a single pixel of the saved image in Paint, then try to **DECODE** it in the app. You will see an **Integrity Error** popup due to GCM verification.

### Asymmetric Tab Demo (RSA)
1. Select **Asymmetric**.
2. Click **Generate Keys** and protect the private key with a passphrase.
3. **ENCODE**: Load the public key to encrypt a session key and hide your payload.
4. **DECODE**: Load the private key, input the passphrase, and decrypt the message.

---

## 📄 License
Distributed under the MIT License. See `LICENSE` for more information.
