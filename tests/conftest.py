import os
import sys
import wave
import struct
import pytest
from PIL import Image
from cryptography.hazmat.primitives.asymmetric import rsa
from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.backends import default_backend

# Add parent directory to sys.path so stego_helper can be imported
sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), "..")))
import stego_helper


@pytest.fixture
def temp_work_dir(tmp_path):
    """Provides a temporary working directory."""
    return tmp_path


@pytest.fixture
def sample_image(tmp_path):
    """Creates a sample 120x120 RGBA image (14,400 pixels = 57,600 slots = 7,200 bytes capacity)."""
    img_path = str(tmp_path / "sample_cover.png")
    img = Image.new("RGBA", (120, 120), color=(73, 109, 137, 255))
    img.save(img_path, "PNG")
    return img_path


@pytest.fixture
def small_image(tmp_path):
    """Creates a very small 4x4 RGBA image (16 pixels = 64 slots = 8 bytes max) for capacity boundary testing."""
    img_path = str(tmp_path / "small_cover.png")
    img = Image.new("RGBA", (4, 4), color=(100, 150, 200, 255))
    img.save(img_path, "PNG")
    return img_path


@pytest.fixture
def sample_wav(tmp_path):
    """Creates a synthetic 1-second 44.1kHz 16-bit mono WAV file (44,100 samples * 2 bytes = 88,200 slots)."""
    wav_path = str(tmp_path / "sample_cover.wav")
    num_samples = 44100
    with wave.open(wav_path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(44100)
        # Generate simple sine wave samples
        frames = bytearray()
        for i in range(num_samples):
            val = int(10000 * (i % 100) / 100)
            frames.extend(struct.pack("<h", val))
        w.writeframes(frames)
    return wav_path


@pytest.fixture
def small_wav(tmp_path):
    """Creates an ultra small WAV file (100 samples * 2 bytes = 200 bytes total) for capacity error testing."""
    wav_path = str(tmp_path / "small_cover.wav")
    with wave.open(wav_path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(44100)
        frames = bytearray([0] * 200)
        w.writeframes(frames)
    return wav_path


@pytest.fixture
def rsa_keypair(tmp_path):
    """Generates an unencrypted RSA 2048-bit key pair."""
    private_key = rsa.generate_private_key(
        public_exponent=65537, key_size=2048, backend=default_backend()
    )
    public_key = private_key.public_key()

    priv_pem = private_key.private_bytes(
        encoding=serialization.Encoding.PEM,
        format=serialization.PrivateFormat.PKCS8,
        encryption_algorithm=serialization.NoEncryption(),
    )
    pub_pem = public_key.public_bytes(
        encoding=serialization.Encoding.PEM,
        format=serialization.PublicFormat.SubjectPublicKeyInfo,
    )

    priv_path = str(tmp_path / "test_private.pem")
    pub_path = str(tmp_path / "test_public.pem")

    with open(priv_path, "wb") as f:
        f.write(priv_pem)
    with open(pub_path, "wb") as f:
        f.write(pub_pem)

    return {"priv_path": priv_path, "pub_path": pub_path, "priv_pem": priv_pem, "pub_pem": pub_pem}


@pytest.fixture
def encrypted_rsa_keypair(tmp_path):
    """Generates a passphrase-protected RSA 2048-bit key pair."""
    passphrase = "SecretPassphrase123!"
    private_key = rsa.generate_private_key(
        public_exponent=65537, key_size=2048, backend=default_backend()
    )
    public_key = private_key.public_key()

    priv_pem = private_key.private_bytes(
        encoding=serialization.Encoding.PEM,
        format=serialization.PrivateFormat.PKCS8,
        encryption_algorithm=serialization.BestAvailableEncryption(passphrase.encode()),
    )
    pub_pem = public_key.public_bytes(
        encoding=serialization.Encoding.PEM,
        format=serialization.PublicFormat.SubjectPublicKeyInfo,
    )

    priv_path = str(tmp_path / "enc_private.pem")
    pub_path = str(tmp_path / "enc_public.pem")

    with open(priv_path, "wb") as f:
        f.write(priv_pem)
    with open(pub_path, "wb") as f:
        f.write(pub_pem)

    return {
        "priv_path": priv_path,
        "pub_path": pub_path,
        "priv_pem": priv_pem,
        "pub_pem": pub_pem,
        "passphrase": passphrase,
    }
