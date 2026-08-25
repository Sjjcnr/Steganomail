import os
import pytest
from PIL import Image
from cryptography.exceptions import InvalidTag
import stego_helper


class TestImageStegoHelpers:
    def test_get_stego_indices_deterministic_with_seed(self):
        seed = b"test_seed_12345"
        idx1 = stego_helper.get_stego_indices(1000, 32, 100, seed)
        idx2 = stego_helper.get_stego_indices(1000, 32, 100, seed)
        assert idx1 == idx2
        assert len(idx1) == 100
        assert all(32 <= i < 1000 for i in idx1)
        assert len(set(idx1)) == 100  # Unique indices

    def test_get_stego_indices_sequential_without_seed(self):
        idx = stego_helper.get_stego_indices(1000, 32, 50, seed=None)
        assert idx == list(range(32, 82))

    def test_embed_and_extract_bits(self):
        payload = b"Hello, Stego!"
        needed_slots = len(payload) * 8
        flat_data = bytearray([0] * (needed_slots + 50))
        indices = list(range(needed_slots))

        stego_helper.embed_bits(flat_data, indices, payload)
        extracted = stego_helper.extract_bits(flat_data, indices, len(payload))
        assert extracted == payload


class TestSymmetricImageStego:
    def test_symmetric_image_hide_and_reveal_roundtrip(self, sample_image, tmp_path):
        password = "ImageStegoPassword99!"
        plaintext = "This is a secret message hidden inside a PNG image."
        stego_output = str(tmp_path / "stego_symmetric.png")

        # Encrypt
        encrypted_payload = stego_helper.encrypt_gcm(plaintext.encode(), password)

        # Hide
        stego_helper.hide_symmetric_in_image(sample_image, encrypted_payload, stego_output, password)
        assert os.path.exists(stego_output)

        # Reveal
        revealed_payload = stego_helper.reveal_symmetric_from_image(stego_output, password)
        assert revealed_payload == encrypted_payload

        # Decrypt
        decrypted = stego_helper.decrypt_gcm(revealed_payload, password)
        assert decrypted.decode() == plaintext

    def test_symmetric_image_tamper_fails_integrity(self, sample_image, tmp_path):
        password = "IntegrityTestPassword!"
        plaintext = "Critical operational data that must not be altered."
        stego_output = str(tmp_path / "stego_tampered.png")

        encrypted_payload = stego_helper.encrypt_gcm(plaintext.encode(), password)
        stego_helper.hide_symmetric_in_image(sample_image, encrypted_payload, stego_output, password)

        # Retrieve exact embedded index to tamper with
        img = Image.open(stego_output).convert("RGBA")
        pixels = bytearray(img.tobytes())
        stego_seed = stego_helper.derive_key(password, b"stego_salt")
        stego_indices = stego_helper.get_stego_indices(len(pixels), 32, len(encrypted_payload) * 8, stego_seed)
        
        # Tamper a guaranteed payload bit
        target_idx = stego_indices[5]
        pixels[target_idx] ^= 0x01
        
        tampered_img = Image.frombytes("RGBA", img.size, bytes(pixels))
        img.close()
        tampered_img.save(stego_output, "PNG")

        # Reveal and decrypt should fail authentication tag verification
        revealed = stego_helper.reveal_symmetric_from_image(stego_output, password)
        with pytest.raises(InvalidTag):
            stego_helper.decrypt_gcm(revealed, password)

    def test_symmetric_image_capacity_overflow(self, small_image, tmp_path):
        password = "CapacityPassword"
        # small_image is 4x4 RGBA = 64 slots. 32 slots for length leaves only 32 slots = 4 bytes max payload
        large_payload = os.urandom(500)
        output_path = str(tmp_path / "overflow.png")

        with pytest.raises(ValueError) as excinfo:
            stego_helper.hide_symmetric_in_image(small_image, large_payload, output_path, password)
        assert "CAPACITY_ERROR" in str(excinfo.value)

    def test_symmetric_image_overwrite_same_file(self, tmp_path):
        img_path = str(tmp_path / "inplace.png")
        img = Image.new("RGBA", (100, 100), color=(50, 100, 150, 255))
        img.save(img_path, "PNG")

        password = "InPlacePassword123"
        encrypted = stego_helper.encrypt_gcm(b"Overwriting the cover file directly.", password)

        # Write to same path
        stego_helper.hide_symmetric_in_image(img_path, encrypted, img_path, password)

        revealed = stego_helper.reveal_symmetric_from_image(img_path, password)
        decrypted = stego_helper.decrypt_gcm(revealed, password)
        assert decrypted == b"Overwriting the cover file directly."


class TestAsymmetricImageStego:
    def test_asymmetric_image_hide_and_reveal_roundtrip(self, sample_image, rsa_keypair, tmp_path):
        plaintext = "Confidential Asymmetric Payload Encrypted with RSA-2048 and AES-GCM"
        stego_output = str(tmp_path / "stego_asymmetric.png")

        # 1. Encrypt hybrid
        rsa_key, aes_payload, session_key = stego_helper.encrypt_hybrid(
            plaintext.encode(), rsa_keypair["pub_pem"]
        )

        # 2. Hide
        stego_helper.hide_asymmetric_in_image(sample_image, rsa_key, aes_payload, stego_output, session_key)
        assert os.path.exists(stego_output)

        # 3. Reveal metadata & RSA key
        extracted_rsa_key, (flat_pixels, payload_len) = stego_helper.reveal_asymmetric_from_image(stego_output)
        assert extracted_rsa_key == rsa_key

        # 4. Decrypt session key using RSA private key
        from cryptography.hazmat.primitives.asymmetric import padding
        from cryptography.hazmat.primitives import hashes, serialization
        from cryptography.hazmat.backends import default_backend

        priv_key = serialization.load_pem_private_key(rsa_keypair["priv_pem"], password=None, backend=default_backend())
        decrypted_session_key = priv_key.decrypt(
            extracted_rsa_key,
            padding.OAEP(
                mgf=padding.MGF1(algorithm=hashes.SHA256()),
                algorithm=hashes.SHA256(),
                label=None,
            ),
        )
        assert decrypted_session_key == session_key

        # 5. Extract AES payload with decrypted session key
        extracted_aes_payload = stego_helper.extract_asymmetric_payload_image(flat_pixels, payload_len, decrypted_session_key)
        assert extracted_aes_payload == aes_payload

        # 6. Decrypt AES payload
        nonce = extracted_aes_payload[:12]
        ciphertext = extracted_aes_payload[12:]
        from cryptography.hazmat.primitives.ciphers.aead import AESGCM
        aesgcm = AESGCM(decrypted_session_key)
        decrypted_plaintext = aesgcm.decrypt(nonce, ciphertext, None)
        assert decrypted_plaintext.decode() == plaintext

    def test_asymmetric_image_too_small_media(self, small_image, rsa_keypair, tmp_path):
        rsa_key, aes_payload, session_key = stego_helper.encrypt_hybrid(b"Short", rsa_keypair["pub_pem"])
        output_path = str(tmp_path / "too_small.png")

        with pytest.raises(ValueError) as excinfo:
            stego_helper.hide_asymmetric_in_image(small_image, rsa_key, aes_payload, output_path, session_key)
        assert "CAPACITY_ERROR" in str(excinfo.value)
