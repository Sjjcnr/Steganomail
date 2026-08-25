import pytest
from cryptography.exceptions import InvalidTag
import stego_helper


class TestKeyValidation:
    def test_valid_public_key(self, rsa_keypair):
        stego_helper.validate_public_key_pem(rsa_keypair["pub_pem"])

    def test_private_key_in_public_slot(self, rsa_keypair):
        with pytest.raises(ValueError, match="PRIVATE_KEY_IN_PUBLIC_SLOT"):
            stego_helper.validate_public_key_pem(rsa_keypair["priv_pem"])

    def test_invalid_public_key_garbage(self):
        with pytest.raises(ValueError, match="INVALID_PUBLIC_KEY"):
            stego_helper.validate_public_key_pem(b"not a valid pem public key")

    def test_valid_private_key_unencrypted(self, rsa_keypair):
        stego_helper.validate_private_key_pem(rsa_keypair["priv_pem"])

    def test_valid_private_key_encrypted(self, encrypted_rsa_keypair):
        stego_helper.validate_private_key_pem(encrypted_rsa_keypair["priv_pem"])

    def test_public_key_in_private_slot(self, rsa_keypair):
        with pytest.raises(ValueError, match="PUBLIC_KEY_IN_PRIVATE_SLOT"):
            stego_helper.validate_private_key_pem(rsa_keypair["pub_pem"])

    def test_invalid_private_key_garbage(self):
        with pytest.raises(ValueError, match="INVALID_PRIVATE_KEY"):
            stego_helper.validate_private_key_pem(b"not a valid pem private key")


class TestSymmetricCrypto:
    def test_derive_key_determinism(self):
        password = "SecurePassword123!"
        salt = b"0123456789abcdef"
        k1 = stego_helper.derive_key(password, salt)
        k2 = stego_helper.derive_key(password, salt)
        assert k1 == k2
        assert len(k1) == 32

    def test_derive_key_different_salt(self):
        password = "SecurePassword123!"
        k1 = stego_helper.derive_key(password, b"0123456789abcdef")
        k2 = stego_helper.derive_key(password, b"fedcba9876543210")
        assert k1 != k2

    def test_encrypt_decrypt_roundtrip(self):
        secret = b"Confidential financial statement data for Q4 2026."
        password = "AlphaBravoCharlie99!"
        ciphertext = stego_helper.encrypt_gcm(secret, password)
        assert len(ciphertext) > len(secret)
        # Salt (16) + Nonce (12) + Tag (16) = at least 44 bytes overhead
        assert len(ciphertext) == len(secret) + 44

        decrypted = stego_helper.decrypt_gcm(ciphertext, password)
        assert decrypted == secret

    def test_decrypt_wrong_password_fails(self):
        secret = b"Top secret instructions"
        ciphertext = stego_helper.encrypt_gcm(secret, "CorrectPassword123")

        with pytest.raises(InvalidTag):
            stego_helper.decrypt_gcm(ciphertext, "WrongPassword456")

    def test_decrypt_tampered_payload_fails(self):
        secret = b"Authentication token data"
        ciphertext = bytearray(stego_helper.encrypt_gcm(secret, "ValidPassword"))
        # Flip a bit in the ciphertext / tag region
        ciphertext[-1] ^= 0x01

        with pytest.raises(InvalidTag):
            stego_helper.decrypt_gcm(bytes(ciphertext), "ValidPassword")

    def test_decrypt_truncated_payload(self):
        with pytest.raises(ValueError, match="Payload too short"):
            stego_helper.decrypt_gcm(b"short", "AnyPassword")


class TestHybridCrypto:
    def test_hybrid_roundtrip_unencrypted_key(self, rsa_keypair):
        secret = b"Secret Asymmetric Hybrid Message - RSA2048 + AES256-GCM"
        rsa_encrypted_key, aes_payload, session_key = stego_helper.encrypt_hybrid(
            secret, rsa_keypair["pub_pem"]
        )

        assert len(rsa_encrypted_key) == 256  # 2048-bit RSA produces 256-byte ciphertext
        assert len(session_key) == 32  # 256-bit AES session key
        assert len(aes_payload) >= len(secret) + 28  # 12-byte nonce + ciphertext + 16-byte tag

        decrypted = stego_helper.decrypt_hybrid(
            rsa_encrypted_key, aes_payload, rsa_keypair["priv_pem"], passphrase=None
        )
        assert decrypted == secret

    def test_hybrid_roundtrip_passphrase_protected_key(self, encrypted_rsa_keypair):
        secret = b"Encrypted with passphrase-protected RSA key pair."
        rsa_encrypted_key, aes_payload, _ = stego_helper.encrypt_hybrid(
            secret, encrypted_rsa_keypair["pub_pem"]
        )

        decrypted = stego_helper.decrypt_hybrid(
            rsa_encrypted_key,
            aes_payload,
            encrypted_rsa_keypair["priv_pem"],
            passphrase=encrypted_rsa_keypair["passphrase"],
        )
        assert decrypted == secret

    def test_hybrid_decrypt_wrong_passphrase_fails(self, encrypted_rsa_keypair):
        secret = b"Testing wrong passphrase on private key."
        rsa_encrypted_key, aes_payload, _ = stego_helper.encrypt_hybrid(
            secret, encrypted_rsa_keypair["pub_pem"]
        )

        with pytest.raises(Exception):
            stego_helper.decrypt_hybrid(
                rsa_encrypted_key,
                aes_payload,
                encrypted_rsa_keypair["priv_pem"],
                passphrase="IncorrectPassphrase999",
            )

    def test_hybrid_decrypt_mismatched_key_fails(self, rsa_keypair, encrypted_rsa_keypair):
        secret = b"Encrypted for KeyPair A, trying to decrypt with KeyPair B."
        rsa_encrypted_key, aes_payload, _ = stego_helper.encrypt_hybrid(
            secret, rsa_keypair["pub_pem"]
        )

        with pytest.raises(Exception):
            stego_helper.decrypt_hybrid(
                rsa_encrypted_key,
                aes_payload,
                encrypted_rsa_keypair["priv_pem"],
                passphrase=encrypted_rsa_keypair["passphrase"],
            )

    def test_hybrid_aes_payload_tampering_fails(self, rsa_keypair):
        secret = b"Tampering test for asymmetric payload."
        rsa_encrypted_key, aes_payload, _ = stego_helper.encrypt_hybrid(
            secret, rsa_keypair["pub_pem"]
        )
        tampered_aes = bytearray(aes_payload)
        tampered_aes[-1] ^= 0x01

        with pytest.raises(InvalidTag):
            stego_helper.decrypt_hybrid(
                rsa_encrypted_key, bytes(tampered_aes), rsa_keypair["priv_pem"]
            )
