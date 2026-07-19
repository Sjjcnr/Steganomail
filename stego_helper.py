import os
import warnings
warnings.filterwarnings("ignore", category=DeprecationWarning)
import random
import hashlib
import wave
import tempfile
import shutil
import base64
import smtplib
from email.mime.multipart import MIMEMultipart
from email.mime.base import MIMEBase
from email import encoders
from PIL import Image

from cryptography.hazmat.primitives.kdf.pbkdf2 import PBKDF2HMAC
from cryptography.hazmat.backends import default_backend
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import padding
from cryptography.hazmat.primitives.ciphers.aead import AESGCM

# ==========================================
# Key Validation Helpers
# ==========================================

def validate_public_key_pem(content: bytes):
    """Validates if key content is a valid PEM public key."""
    if b"PRIVATE KEY" in content:
        raise ValueError("PRIVATE_KEY_IN_PUBLIC_SLOT")
    if b"BEGIN PUBLIC KEY" not in content:
        raise ValueError("INVALID_PUBLIC_KEY")

def validate_private_key_pem(content: bytes):
    """Validates if key content is a valid PEM private key."""
    if b"BEGIN PUBLIC KEY" in content and b"PRIVATE KEY" not in content:
        raise ValueError("PUBLIC_KEY_IN_PRIVATE_SLOT")
    if b"BEGIN PRIVATE KEY" not in content and b"BEGIN ENCRYPTED PRIVATE KEY" not in content:
        raise ValueError("INVALID_PRIVATE_KEY")

# ==========================================
# 1. Cryptographic Helpers (AES-GCM & PBKDF2)
# ==========================================

def derive_key(password: str, salt: bytes) -> bytes:
    """Derives a 32-byte key from a password using PBKDF2HMAC."""
    kdf = PBKDF2HMAC(
        algorithm=hashes.SHA256(),
        salt=salt,
        iterations=100000,
        length=32,
        backend=default_backend()
    )
    return kdf.derive(password.encode())

def encrypt_gcm(data: bytes, password: str) -> bytes:
    """Encrypts bytes using AES-GCM. Returns concatenated: salt (16B) + nonce (12B) + ciphertext + tag."""
    salt = os.urandom(16)
    key = derive_key(password, salt)
    nonce = os.urandom(12)
    aesgcm = AESGCM(key)
    ciphertext_with_tag = aesgcm.encrypt(nonce, data, None)
    return salt + nonce + ciphertext_with_tag

def decrypt_gcm(payload: bytes, password: str) -> bytes:
    """Decrypts AES-GCM payload. Expects concatenation format."""
    if len(payload) < 28:
        raise ValueError("Payload too short to contain AES-GCM headers.")
    salt = payload[:16]
    nonce = payload[16:28]
    ciphertext_with_tag = payload[28:]
    
    key = derive_key(password, salt)
    aesgcm = AESGCM(key)
    return aesgcm.decrypt(nonce, ciphertext_with_tag, None)

# ==========================================
# 2. Hybrid Asymmetric Cryptography Helpers
# ==========================================

def encrypt_hybrid(data: bytes, public_key_pem: bytes) -> tuple[bytes, bytes, bytes]:
    """
    Encrypts payload using a random AES-GCM session key.
    Encrypts the AES session key using the recipient's RSA public key.
    Returns (rsa_encrypted_key, aes_payload).
    """
    public_key = serialization.load_pem_public_key(public_key_pem, backend=default_backend())
    
    # 1. Generate session key
    session_key = os.urandom(32)
    
    # 2. Encrypt payload with AES-GCM
    nonce = os.urandom(12)
    aesgcm = AESGCM(session_key)
    ciphertext_with_tag = aesgcm.encrypt(nonce, data, None)
    aes_payload = nonce + ciphertext_with_tag
    
    # 3. Encrypt session key with RSA
    rsa_encrypted_key = public_key.encrypt(
        session_key,
        padding.OAEP(
            mgf=padding.MGF1(algorithm=hashes.SHA256()),
            algorithm=hashes.SHA256(),
            label=None
        )
    )
    return rsa_encrypted_key, aes_payload, session_key

def decrypt_hybrid(rsa_encrypted_key: bytes, aes_payload: bytes, private_key_pem: bytes, passphrase: str = None) -> bytes:
    """
    Decrypts the RSA-encrypted session key, then decrypts the AES payload.
    """
    password_bytes = passphrase.encode() if passphrase else None
    private_key = serialization.load_pem_private_key(
        private_key_pem,
        password=password_bytes,
        backend=default_backend()
    )
    
    # 1. Decrypt session key
    session_key = private_key.decrypt(
        rsa_encrypted_key,
        padding.OAEP(
            mgf=padding.MGF1(algorithm=hashes.SHA256()),
            algorithm=hashes.SHA256(),
            label=None
        )
    )
    
    # 2. Decrypt AES payload
    if len(aes_payload) < 12:
        raise ValueError("AES payload too short.")
    nonce = aes_payload[:12]
    ciphertext_with_tag = aes_payload[12:]
    
    aesgcm = AESGCM(session_key)
    return aesgcm.decrypt(nonce, ciphertext_with_tag, None)

# ==========================================
# 3. Custom Key-Seeded LSB Steganography
# ==========================================

def get_stego_indices(total_slots: int, offset: int, needed_slots: int, seed: bytes = None) -> list[int]:
    """Generates needed_slots unique indices from offset to total_slots - 1 using a seeded PRNG."""
    if seed:
        seed_int = int.from_bytes(hashlib.sha256(seed).digest(), 'big')
        rng = random.Random(seed_int)
        return rng.sample(range(offset, total_slots), needed_slots)
    else:
        return list(range(offset, offset + needed_slots))

def embed_bits(flat_data: bytearray, indices: list[int], payload: bytes):
    """Embeds bits of payload into the LSBs of flat_data at the specified indices."""
    bit_index = 0
    total_bits = len(payload) * 8
    
    for byte in payload:
        for bit_pos in range(8):
            bit = (byte >> (7 - bit_pos)) & 1
            idx = indices[bit_index]
            flat_data[idx] = (flat_data[idx] & 254) | bit
            bit_index += 1

def extract_bits(flat_data: bytearray, indices: list[int], num_bytes: int) -> bytes:
    """Extracts bits from flat_data at specified indices and reconstructs num_bytes of payload."""
    payload_bits = []
    total_bits = num_bytes * 8
    for idx in indices[:total_bits]:
        payload_bits.append(flat_data[idx] & 1)
        
    payload_bytes = bytearray()
    for i in range(0, len(payload_bits), 8):
        byte = 0
        for bit in payload_bits[i:i+8]:
            byte = (byte << 1) | bit
        payload_bytes.append(byte)
    return bytes(payload_bytes)

# --- Image LSB Steganography ---

def hide_symmetric_in_image(image_path: str, payload_bytes: bytes, output_path: str, password: str):
    """Hides payload symmetrically in image. First 32 slots store length sequentially, rest shuffled."""
    img = Image.open(image_path)
    img = img.convert('RGBA')
    flat_pixels = bytearray(img.tobytes())
    total_slots = len(flat_pixels)
    payload_len = len(payload_bytes)
    
    # 32 slots for length, 8 slots per byte
    needed_slots = 32 + (payload_len * 8)
    if needed_slots > total_slots:
        raise ValueError(f"CAPACITY_ERROR:needed_bytes={needed_slots // 8}:available_bytes={total_slots // 8}")
        
    # 1. Embed length (32-bit big-endian) sequentially in first 32 slots
    for i in range(32):
        bit = (payload_len >> (31 - i)) & 1
        flat_pixels[i] = (flat_pixels[i] & 254) | bit
        
    # 2. Derive key from password to seed PRNG, then sample and embed payload
    salt_dummy = b"stego_salt"  # fixed salt just for stego seeding (confidentiality is in encryption)
    stego_seed = derive_key(password, salt_dummy)
    stego_indices = get_stego_indices(total_slots, 32, payload_len * 8, stego_seed)
    
    embed_bits(flat_pixels, stego_indices, payload_bytes)
    
    # Save modified image
    new_img = Image.frombytes('RGBA', img.size, bytes(flat_pixels))
    img.close()  # Release input file handle before writing
    
    # Use temp file only when overwriting the same cover file to avoid contention
    if os.path.abspath(image_path) == os.path.abspath(output_path):
        out_dir = os.path.dirname(os.path.abspath(output_path))
        temp_fd, temp_path = tempfile.mkstemp(suffix='.png', dir=out_dir)
        try:
            os.close(temp_fd)
            new_img.save(temp_path, 'PNG')
            os.replace(temp_path, output_path)
        except Exception:
            if os.path.exists(temp_path):
                os.remove(temp_path)
            raise
    else:
        new_img.save(output_path, 'PNG')

def reveal_symmetric_from_image(image_path: str, password: str) -> bytes:
    """Extracts symmetrically hidden payload from image."""
    img = Image.open(image_path)
    img = img.convert('RGBA')
    flat_pixels = bytearray(img.tobytes())
        
    # 1. Extract length from first 32 slots
    payload_len = 0
    for i in range(32):
        bit = flat_pixels[i] & 1
        payload_len = (payload_len << 1) | bit
        
    if payload_len * 8 > len(flat_pixels) - 32 or payload_len <= 0:
        raise ValueError("INVALID_STEGO_STRUCTURE")
        
    # 2. Derive stego seed and sample remaining indices to extract
    salt_dummy = b"stego_salt"
    stego_seed = derive_key(password, salt_dummy)
    stego_indices = get_stego_indices(len(flat_pixels), 32, payload_len * 8, stego_seed)
    
    return extract_bits(flat_pixels, stego_indices, payload_len)

def hide_asymmetric_in_image(image_path: str, rsa_encrypted_key: bytes, aes_payload: bytes, output_path: str, session_key: bytes):
    """
    Hides:
    - 256 bytes RSA encrypted session key sequentially in slots 0 to 2047.
    - 4 bytes length of AES payload sequentially in slots 2048 to 2079.
    - Shuffled AES payload starting from slot 2080, using session_key as seed.
    """
    if len(rsa_encrypted_key) != 256:
        raise ValueError("RSA key must be exactly 256 bytes (for 2048-bit key).")
        
    img = Image.open(image_path)
    img = img.convert('RGBA')
    flat_pixels = bytearray(img.tobytes())
    total_slots = len(flat_pixels)
    aes_payload_len = len(aes_payload)
    
    # 2048 slots for RSA key, 32 for length, 8 slots per byte of payload
    needed_slots = 2080 + (aes_payload_len * 8)
    if needed_slots > total_slots:
        raise ValueError(f"CAPACITY_ERROR:needed_bytes={needed_slots // 8}:available_bytes={total_slots // 8}")
        
    # 1. Hide RSA encrypted key sequentially (slots 0 to 2047)
    rsa_indices = list(range(2048))
    embed_bits(flat_pixels, rsa_indices, rsa_encrypted_key)
    
    # 2. Hide length sequentially (slots 2048 to 2079)
    for i in range(32):
        bit = (aes_payload_len >> (31 - i)) & 1
        flat_pixels[2048 + i] = (flat_pixels[2048 + i] & 254) | bit
        
    # 3. Sample remaining indices with session_key as seed and hide AES payload
    stego_indices = get_stego_indices(total_slots, 2080, aes_payload_len * 8, session_key)
    embed_bits(flat_pixels, stego_indices, aes_payload)
    
    # Save modified image
    new_img = Image.frombytes('RGBA', img.size, bytes(flat_pixels))
    img.close()  # Release input file handle before writing
    
    # Use temp file only when overwriting the same cover file
    if os.path.abspath(image_path) == os.path.abspath(output_path):
        out_dir = os.path.dirname(os.path.abspath(output_path))
        temp_fd, temp_path = tempfile.mkstemp(suffix='.png', dir=out_dir)
        try:
            os.close(temp_fd)
            new_img.save(temp_path, 'PNG')
            os.replace(temp_path, output_path)
        except Exception:
            if os.path.exists(temp_path):
                os.remove(temp_path)
            raise
    else:
        new_img.save(output_path, 'PNG')

def reveal_asymmetric_from_image(image_path: str) -> tuple[bytes, tuple[bytearray, int]]:
    """Extracts (rsa_encrypted_key, aes_payload_info) from asymmetric stego image."""
    img = Image.open(image_path)
    img = img.convert('RGBA')
    flat_pixels = bytearray(img.tobytes())
        
    if len(flat_pixels) < 2080:
        raise ValueError("STEGO_MEDIA_TOO_SMALL")
        
    # 1. Extract RSA encrypted key (first 2048 slots)
    rsa_indices = list(range(2048))
    rsa_encrypted_key = extract_bits(flat_pixels, rsa_indices, 256)
    
    # 2. Extract AES payload length (slots 2048 to 2079)
    aes_payload_len = 0
    for i in range(32):
        bit = flat_pixels[2048 + i] & 1
        aes_payload_len = (aes_payload_len << 1) | bit
        
    if 2080 + (aes_payload_len * 8) > len(flat_pixels) or aes_payload_len <= 0:
        raise ValueError("INVALID_STEGO_STRUCTURE")
        
    return rsa_encrypted_key, (flat_pixels, aes_payload_len)

def extract_asymmetric_payload_image(flat_pixels: bytearray, aes_payload_len: int, session_key: bytes) -> bytes:
    """Completes asymmetric image payload extraction after session key is decrypted."""
    stego_indices = get_stego_indices(len(flat_pixels), 2080, aes_payload_len * 8, session_key)
    return extract_bits(flat_pixels, stego_indices, aes_payload_len)

# --- Audio LSB Steganography ---

def hide_symmetric_in_audio(audio_path: str, payload_bytes: bytes, output_path: str, password: str):
    """Hides payload symmetrically in audio WAV frames."""
    song = wave.open(audio_path, mode='rb')
    params = song.getparams()
    frame_bytes = bytearray(song.readframes(song.getnframes()))
    song.close()
    
    total_slots = len(frame_bytes)
    payload_len = len(payload_bytes)
    
    needed_slots = 32 + (payload_len * 8)
    if needed_slots > total_slots:
        raise ValueError(f"CAPACITY_ERROR:needed_bytes={needed_slots // 8}:available_bytes={total_slots // 8}")
        
    # 1. Hide length
    for i in range(32):
        bit = (payload_len >> (31 - i)) & 1
        frame_bytes[i] = (frame_bytes[i] & 254) | bit
        
    # 2. Sample remaining and hide
    salt_dummy = b"stego_salt"
    stego_seed = derive_key(password, salt_dummy)
    stego_indices = get_stego_indices(total_slots, 32, payload_len * 8, stego_seed)
    
    embed_bits(frame_bytes, stego_indices, payload_bytes)
    
    # Use temp file only when overwriting the same cover file
    if os.path.abspath(audio_path) == os.path.abspath(output_path):
        out_dir = os.path.dirname(os.path.abspath(output_path))
        temp_fd, temp_path = tempfile.mkstemp(suffix='.wav', dir=out_dir)
        try:
            os.close(temp_fd)
            with wave.open(temp_path, 'wb') as modified_song:
                modified_song.setparams(params)
                modified_song.writeframes(bytes(frame_bytes))
            os.replace(temp_path, output_path)
        except Exception:
            if os.path.exists(temp_path):
                os.remove(temp_path)
            raise
    else:
        with wave.open(output_path, 'wb') as modified_song:
            modified_song.setparams(params)
            modified_song.writeframes(bytes(frame_bytes))

def reveal_symmetric_from_audio(audio_path: str, password: str) -> bytes:
    """Extracts symmetrically hidden payload from audio."""
    song = wave.open(audio_path, mode='rb')
    frame_bytes = bytearray(song.readframes(song.getnframes()))
    song.close()
    
    # 1. Extract length
    payload_len = 0
    for i in range(32):
        bit = frame_bytes[i] & 1
        payload_len = (payload_len << 1) | bit
        
    if payload_len * 8 > len(frame_bytes) - 32 or payload_len <= 0:
        raise ValueError("INVALID_STEGO_STRUCTURE")
        
    # 2. Extract payload
    salt_dummy = b"stego_salt"
    stego_seed = derive_key(password, salt_dummy)
    stego_indices = get_stego_indices(len(frame_bytes), 32, payload_len * 8, stego_seed)
    
    return extract_bits(frame_bytes, stego_indices, payload_len)

def hide_asymmetric_in_audio(audio_path: str, rsa_encrypted_key: bytes, aes_payload: bytes, output_path: str, session_key: bytes):
    """Hides asymmetric data in audio WAV frames."""
    if len(rsa_encrypted_key) != 256:
        raise ValueError("RSA key must be 256 bytes.")
        
    song = wave.open(audio_path, mode='rb')
    params = song.getparams()
    frame_bytes = bytearray(song.readframes(song.getnframes()))
    song.close()
    
    total_slots = len(frame_bytes)
    aes_payload_len = len(aes_payload)
    
    needed_slots = 2080 + (aes_payload_len * 8)
    if needed_slots > total_slots:
        raise ValueError(f"CAPACITY_ERROR:needed_bytes={needed_slots // 8}:available_bytes={total_slots // 8}")
        
    # 1. Hide RSA key
    rsa_indices = list(range(2048))
    embed_bits(frame_bytes, rsa_indices, rsa_encrypted_key)
    
    # 2. Hide length
    for i in range(32):
        bit = (aes_payload_len >> (31 - i)) & 1
        frame_bytes[2048 + i] = (frame_bytes[2048 + i] & 254) | bit
        
    # 3. Sample and hide AES payload
    stego_indices = get_stego_indices(total_slots, 2080, aes_payload_len * 8, session_key)
    embed_bits(frame_bytes, stego_indices, aes_payload)
    
    # Use temp file only when overwriting the same cover file
    if os.path.abspath(audio_path) == os.path.abspath(output_path):
        out_dir = os.path.dirname(os.path.abspath(output_path))
        temp_fd, temp_path = tempfile.mkstemp(suffix='.wav', dir=out_dir)
        try:
            os.close(temp_fd)
            with wave.open(temp_path, 'wb') as modified_song:
                modified_song.setparams(params)
                modified_song.writeframes(bytes(frame_bytes))
            os.replace(temp_path, output_path)
        except Exception:
            if os.path.exists(temp_path):
                os.remove(temp_path)
            raise
    else:
        with wave.open(output_path, 'wb') as modified_song:
            modified_song.setparams(params)
            modified_song.writeframes(bytes(frame_bytes))

def reveal_asymmetric_from_audio(audio_path: str) -> tuple[bytes, tuple[bytearray, int]]:
    """Extracts (rsa_encrypted_key, aes_payload_info) from asymmetric stego audio."""
    song = wave.open(audio_path, mode='rb')
    frame_bytes = bytearray(song.readframes(song.getnframes()))
    song.close()
    
    if len(frame_bytes) < 2080:
        raise ValueError("STEGO_MEDIA_TOO_SMALL")
        
    # 1. Extract RSA key
    rsa_indices = list(range(2048))
    rsa_encrypted_key = extract_bits(frame_bytes, rsa_indices, 256)
    
    # 2. Extract length
    aes_payload_len = 0
    for i in range(32):
        bit = frame_bytes[2048 + i] & 1
        aes_payload_len = (aes_payload_len << 1) | bit
        
    if 2080 + (aes_payload_len * 8) > len(frame_bytes) or aes_payload_len <= 0:
        raise ValueError("INVALID_STEGO_STRUCTURE")
        
    return rsa_encrypted_key, (frame_bytes, aes_payload_len)

def extract_asymmetric_payload_audio(frame_bytes: bytearray, aes_payload_len: int, session_key: bytes) -> bytes:
    """Completes asymmetric audio payload extraction after session key is decrypted."""
    stego_indices = get_stego_indices(len(frame_bytes), 2080, aes_payload_len * 8, session_key)
    return extract_bits(frame_bytes, stego_indices, aes_payload_len)

# ==========================================
# 4. Secure Email Sender
# ==========================================

def send_stego_email(sender_email: str, sender_password: str, smtp_server: str, smtp_port: int, receiver_email: str, file_path: str):
    """Sends the stego file to a receiver using SMTP over SSL/TLS."""
    msg = MIMEMultipart()
    msg['From'] = sender_email
    msg['To'] = receiver_email
    msg['Subject'] = "Secure Stego Attachment"
    
    filename = os.path.basename(file_path)
    
    with open(file_path, "rb") as attachment:
        part = MIMEBase("application", "octet-stream")
        part.set_payload(attachment.read())
        encoders.encode_base64(part)
        part.add_header(
            "Content-Disposition",
            f"attachment; filename= {filename}",
        )
        msg.attach(part)
        
    text = msg.as_string()
    
    # Establish connection depending on SSL/TLS port
    if int(smtp_port) == 465:
        # SMTP over SSL
        server = smtplib.SMTP_SSL(smtp_server, int(smtp_port))
    else:
        # SMTP with STARTTLS
        server = smtplib.SMTP(smtp_server, int(smtp_port))
        server.starttls()
        
    server.login(sender_email, sender_password)
    server.sendmail(sender_email, receiver_email, text)
    server.quit()
