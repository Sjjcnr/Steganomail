import os
import wave
import pytest
from cryptography.exceptions import InvalidTag
from cryptography.hazmat.primitives.asymmetric import padding
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.backends import default_backend
from cryptography.hazmat.primitives.ciphers.aead import AESGCM
import stego_helper


class TestSymmetricAudioStego:
    def test_symmetric_audio_hide_and_reveal_roundtrip(self, sample_wav, tmp_path):
        password = "AudioStegoPassword456!"
        plaintext = "Confidential audio steganography payload embedded in WAV frames."
        stego_output = str(tmp_path / "stego_symmetric.wav")

        # 1. Encrypt
        encrypted_payload = stego_helper.encrypt_gcm(plaintext.encode(), password)

        # 2. Hide
        stego_helper.hide_symmetric_in_audio(sample_wav, encrypted_payload, stego_output, password)
        assert os.path.exists(stego_output)

        # 3. Reveal
        revealed_payload = stego_helper.reveal_symmetric_from_audio(stego_output, password)
        assert revealed_payload == encrypted_payload

        # 4. Decrypt
        decrypted = stego_helper.decrypt_gcm(revealed_payload, password)
        assert decrypted.decode() == plaintext

    def test_symmetric_audio_tamper_fails_integrity(self, sample_wav, tmp_path):
        password = "AudioIntegrityCheck!"
        plaintext = "Audio secret payload that will be modified in transit."
        stego_output = str(tmp_path / "stego_tampered.wav")

        encrypted_payload = stego_helper.encrypt_gcm(plaintext.encode(), password)
        stego_helper.hide_symmetric_in_audio(sample_wav, encrypted_payload, stego_output, password)

        # Retrieve exact embedded index to tamper with
        with wave.open(stego_output, "rb") as r:
            params = r.getparams()
            frames = bytearray(r.readframes(r.getnframes()))

        stego_seed = stego_helper.derive_key(password, b"stego_salt")
        stego_indices = stego_helper.get_stego_indices(len(frames), 32, len(encrypted_payload) * 8, stego_seed)
        
        # Tamper a guaranteed payload bit
        target_idx = stego_indices[10]
        frames[target_idx] ^= 0x01

        with wave.open(stego_output, "wb") as w:
            w.setparams(params)
            w.writeframes(bytes(frames))

        revealed = stego_helper.reveal_symmetric_from_audio(stego_output, password)
        with pytest.raises(InvalidTag):
            stego_helper.decrypt_gcm(revealed, password)

    def test_symmetric_audio_capacity_overflow(self, small_wav, tmp_path):
        password = "AudioOverflowPassword"
        large_payload = os.urandom(1000)
        output_path = str(tmp_path / "audio_overflow.wav")

        with pytest.raises(ValueError) as excinfo:
            stego_helper.hide_symmetric_in_audio(small_wav, large_payload, output_path, password)
        assert "CAPACITY_ERROR" in str(excinfo.value)

    def test_symmetric_audio_overwrite_same_file(self, tmp_path, sample_wav):
        import shutil
        test_file = str(tmp_path / "audio_inplace.wav")
        shutil.copy(sample_wav, test_file)

        password = "AudioInplacePassword123"
        encrypted = stego_helper.encrypt_gcm(b"In-place WAV audio test message", password)

        # Hide to the same path
        stego_helper.hide_symmetric_in_audio(test_file, encrypted, test_file, password)

        revealed = stego_helper.reveal_symmetric_from_audio(test_file, password)
        decrypted = stego_helper.decrypt_gcm(revealed, password)
        assert decrypted == b"In-place WAV audio test message"


class TestAsymmetricAudioStego:
    def test_asymmetric_audio_hide_and_reveal_roundtrip(self, sample_wav, rsa_keypair, tmp_path):
        plaintext = "Hybrid Asymmetric Secret Data Hidden In WAV Audio"
        stego_output = str(tmp_path / "stego_asym_audio.wav")

        # 1. Encrypt
        rsa_key, aes_payload, session_key = stego_helper.encrypt_hybrid(
            plaintext.encode(), rsa_keypair["pub_pem"]
        )

        # 2. Hide
        stego_helper.hide_asymmetric_in_audio(sample_wav, rsa_key, aes_payload, stego_output, session_key)
        assert os.path.exists(stego_output)

        # 3. Reveal metadata & RSA key
        extracted_rsa_key, (frame_bytes, payload_len) = stego_helper.reveal_asymmetric_from_audio(stego_output)
        assert extracted_rsa_key == rsa_key

        # 4. Decrypt session key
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

        # 5. Extract AES payload with session key
        extracted_aes_payload = stego_helper.extract_asymmetric_payload_audio(frame_bytes, payload_len, decrypted_session_key)
        assert extracted_aes_payload == aes_payload

        # 6. Decrypt AES payload
        nonce = extracted_aes_payload[:12]
        ciphertext = extracted_aes_payload[12:]
        aesgcm = AESGCM(decrypted_session_key)
        decrypted_plaintext = aesgcm.decrypt(nonce, ciphertext, None)
        assert decrypted_plaintext.decode() == plaintext

    def test_asymmetric_audio_too_small_media(self, small_wav, rsa_keypair, tmp_path):
        rsa_key, aes_payload, session_key = stego_helper.encrypt_hybrid(b"Short", rsa_keypair["pub_pem"])
        output_path = str(tmp_path / "audio_too_small.wav")

        with pytest.raises(ValueError) as excinfo:
            stego_helper.hide_asymmetric_in_audio(small_wav, rsa_key, aes_payload, output_path, session_key)
        assert "CAPACITY_ERROR" in str(excinfo.value)
