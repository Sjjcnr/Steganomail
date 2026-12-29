package com.sjjcnr.steganomail

import org.bouncycastle.asn1.pkcs.PrivateKeyInfo
import org.bouncycastle.asn1.x509.SubjectPublicKeyInfo
import org.bouncycastle.crypto.digests.SHA256Digest
import org.bouncycastle.crypto.generators.PKCS5S2ParametersGenerator
import org.bouncycastle.crypto.params.KeyParameter
import org.bouncycastle.jce.provider.BouncyCastleProvider
import org.bouncycastle.openssl.PEMKeyPair
import org.bouncycastle.openssl.PEMParser
import org.bouncycastle.openssl.jcajce.JcaPEMKeyConverter
import org.bouncycastle.openssl.jcajce.JcaPEMWriter
import org.bouncycastle.openssl.jcajce.JcaPKCS8Generator
import org.bouncycastle.openssl.jcajce.JceOpenSSLPKCS8DecryptorProviderBuilder
import org.bouncycastle.openssl.jcajce.JceOpenSSLPKCS8EncryptorBuilder
import org.bouncycastle.pkcs.PKCS8EncryptedPrivateKeyInfo
import java.io.StringReader
import java.io.StringWriter
import java.security.KeyFactory
import java.security.KeyPairGenerator
import java.security.PrivateKey
import java.security.PublicKey
import java.security.SecureRandom
import java.security.spec.MGF1ParameterSpec
import java.security.spec.X509EncodedKeySpec
import javax.crypto.AEADBadTagException
import javax.crypto.Cipher
import javax.crypto.spec.GCMParameterSpec
import javax.crypto.spec.OAEPParameterSpec
import javax.crypto.spec.PSource
import javax.crypto.spec.SecretKeySpec

/**
 * OpenSSL / Python `cryptography`-compatible cryptographic engine:
 * - PBKDF2-HMAC-SHA256 (100,000 iterations, 32-byte key)
 * - AES-256-GCM (16B salt + 12B nonce + ciphertext + 16B tag)
 * - RSA-2048 OAEP (SHA-256 + MGF1-SHA-256 + empty label)
 * - PKCS#8 PEM (unencrypted & PBES2/AES-256-CBC/HMAC-SHA256 encrypted)
 *
 * Always passes an explicit BouncyCastleProvider instance so Android's stripped
 * built-in BC provider never interferes.
 */
object CryptoEngine {
    private val bcProvider = BouncyCastleProvider()
    private val secureRandom = SecureRandom()

    const val PBKDF2_ITERATIONS = 100_000
    const val SALT_LEN = 16
    const val NONCE_LEN = 12
    const val TAG_BITS = 128
    const val KEY_LEN = 32
    val STEGO_SALT = "stego_salt".toByteArray(Charsets.UTF_8)

    private val OAEP_SPEC = OAEPParameterSpec(
        "SHA-256",
        "MGF1",
        MGF1ParameterSpec.SHA256,
        PSource.PSpecified.DEFAULT
    )

    fun validatePublicKeyPem(content: ByteArray) {
        val text = content.toString(Charsets.UTF_8)
        if (text.contains("PRIVATE KEY")) {
            throw IllegalArgumentException("PRIVATE_KEY_IN_PUBLIC_SLOT")
        }
        if (!text.contains("BEGIN PUBLIC KEY")) {
            throw IllegalArgumentException("INVALID_PUBLIC_KEY")
        }
    }

    fun validatePrivateKeyPem(content: ByteArray) {
        val text = content.toString(Charsets.UTF_8)
        if (text.contains("BEGIN PUBLIC KEY") && !text.contains("PRIVATE KEY")) {
            throw IllegalArgumentException("PUBLIC_KEY_IN_PRIVATE_SLOT")
        }
        if (!text.contains("BEGIN PRIVATE KEY") && !text.contains("BEGIN ENCRYPTED PRIVATE KEY")) {
            throw IllegalArgumentException("INVALID_PRIVATE_KEY")
        }
    }

    fun deriveKey(password: String, salt: ByteArray): ByteArray {
        val gen = PKCS5S2ParametersGenerator(SHA256Digest())
        gen.init(password.toByteArray(Charsets.UTF_8), salt, PBKDF2_ITERATIONS)
        return (gen.generateDerivedParameters(KEY_LEN * 8) as KeyParameter).key
    }

    fun encryptGcm(data: ByteArray, password: String): ByteArray {
        val salt = ByteArray(SALT_LEN).also { secureRandom.nextBytes(it) }
        val key = deriveKey(password, salt)
        val nonce = ByteArray(NONCE_LEN).also { secureRandom.nextBytes(it) }

        val cipher = Cipher.getInstance("AES/GCM/NoPadding", bcProvider)
        cipher.init(Cipher.ENCRYPT_MODE, SecretKeySpec(key, "AES"), GCMParameterSpec(TAG_BITS, nonce))
        val ctWithTag = cipher.doFinal(data)

        val out = ByteArray(SALT_LEN + NONCE_LEN + ctWithTag.size)
        System.arraycopy(salt, 0, out, 0, SALT_LEN)
        System.arraycopy(nonce, 0, out, SALT_LEN, NONCE_LEN)
        System.arraycopy(ctWithTag, 0, out, SALT_LEN + NONCE_LEN, ctWithTag.size)
        return out
    }

    fun decryptGcm(payload: ByteArray, password: String): ByteArray {
        if (payload.size < 28) {
            throw IllegalArgumentException("Payload too short to contain AES-GCM headers.")
        }
        val salt = payload.copyOfRange(0, SALT_LEN)
        val nonce = payload.copyOfRange(SALT_LEN, SALT_LEN + NONCE_LEN)
        val ctWithTag = payload.copyOfRange(SALT_LEN + NONCE_LEN, payload.size)

        val key = deriveKey(password, salt)
        val cipher = Cipher.getInstance("AES/GCM/NoPadding", bcProvider)
        cipher.init(Cipher.DECRYPT_MODE, SecretKeySpec(key, "AES"), GCMParameterSpec(TAG_BITS, nonce))
        return try {
            cipher.doFinal(ctWithTag)
        } catch (e: AEADBadTagException) {
            throw SecurityException("INVALID_TAG", e)
        }
    }

    data class HybridEncrypted(
        val rsaEncryptedKey: ByteArray,
        val aesPayload: ByteArray,
        val sessionKey: ByteArray
    )

    fun loadPublicKey(pemBytes: ByteArray): PublicKey {
        validatePublicKeyPem(pemBytes)
        val pemText = pemBytes.toString(Charsets.UTF_8)
        PEMParser(StringReader(pemText)).use { parser ->
            val obj = parser.readObject()
                ?: throw IllegalArgumentException("INVALID_PUBLIC_KEY")
            return when (obj) {
                is SubjectPublicKeyInfo -> {
                    val keyFactory = KeyFactory.getInstance("RSA", bcProvider)
                    keyFactory.generatePublic(X509EncodedKeySpec(obj.encoded))
                }
                else -> throw IllegalArgumentException("INVALID_PUBLIC_KEY")
            }
        }
    }

    fun loadPrivateKey(pemBytes: ByteArray, passphrase: String?): PrivateKey {
        validatePrivateKeyPem(pemBytes)
        val pemText = pemBytes.toString(Charsets.UTF_8)
        val converter = JcaPEMKeyConverter().setProvider(bcProvider)
        PEMParser(StringReader(pemText)).use { parser ->
            val obj = parser.readObject()
                ?: throw IllegalArgumentException("INVALID_PRIVATE_KEY")
            return when (obj) {
                is PrivateKeyInfo -> converter.getPrivateKey(obj)
                is PEMKeyPair -> converter.getPrivateKey(obj.privateKeyInfo)
                is PKCS8EncryptedPrivateKeyInfo -> {
                    if (passphrase.isNullOrEmpty()) {
                        throw IllegalArgumentException("PASSPHRASE_REQUIRED")
                    }
                    try {
                        val decryptor = JceOpenSSLPKCS8DecryptorProviderBuilder()
                            .setProvider(bcProvider)
                            .build(passphrase.toCharArray())
                        converter.getPrivateKey(obj.decryptPrivateKeyInfo(decryptor))
                    } catch (e: Exception) {
                        throw SecurityException("BAD_KEY_PASSPHRASE", e)
                    }
                }
                else -> throw IllegalArgumentException("INVALID_PRIVATE_KEY")
            }
        }
    }

    fun encryptHybrid(data: ByteArray, publicKeyPem: ByteArray): HybridEncrypted {
        val publicKey = loadPublicKey(publicKeyPem)
        val sessionKey = ByteArray(KEY_LEN).also { secureRandom.nextBytes(it) }
        val nonce = ByteArray(NONCE_LEN).also { secureRandom.nextBytes(it) }

        val aesCipher = Cipher.getInstance("AES/GCM/NoPadding", bcProvider)
        aesCipher.init(Cipher.ENCRYPT_MODE, SecretKeySpec(sessionKey, "AES"), GCMParameterSpec(TAG_BITS, nonce))
        val ctWithTag = aesCipher.doFinal(data)

        val aesPayload = ByteArray(NONCE_LEN + ctWithTag.size)
        System.arraycopy(nonce, 0, aesPayload, 0, NONCE_LEN)
        System.arraycopy(ctWithTag, 0, aesPayload, NONCE_LEN, ctWithTag.size)

        val rsaCipher = Cipher.getInstance("RSA/ECB/OAEPPadding", bcProvider)
        rsaCipher.init(Cipher.ENCRYPT_MODE, publicKey, OAEP_SPEC)
        val rsaEncryptedKey = rsaCipher.doFinal(sessionKey)
        if (rsaEncryptedKey.size != 256) {
            throw IllegalArgumentException("RSA_KEY_MUST_BE_2048_BITS")
        }
        return HybridEncrypted(rsaEncryptedKey, aesPayload, sessionKey)
    }

    fun decryptSessionKey(rsaEncryptedKey: ByteArray, privateKey: PrivateKey): ByteArray {
        val rsaCipher = Cipher.getInstance("RSA/ECB/OAEPPadding", bcProvider)
        rsaCipher.init(Cipher.DECRYPT_MODE, privateKey, OAEP_SPEC)
        return rsaCipher.doFinal(rsaEncryptedKey)
    }

    fun decryptAesWithSessionKey(aesPayload: ByteArray, sessionKey: ByteArray): ByteArray {
        if (aesPayload.size < 12) {
            throw IllegalArgumentException("AES payload too short.")
        }
        val nonce = aesPayload.copyOfRange(0, NONCE_LEN)
        val ctWithTag = aesPayload.copyOfRange(NONCE_LEN, aesPayload.size)

        val cipher = Cipher.getInstance("AES/GCM/NoPadding", bcProvider)
        cipher.init(Cipher.DECRYPT_MODE, SecretKeySpec(sessionKey, "AES"), GCMParameterSpec(TAG_BITS, nonce))
        return try {
            cipher.doFinal(ctWithTag)
        } catch (e: AEADBadTagException) {
            throw SecurityException("INVALID_TAG", e)
        }
    }

    data class GeneratedKeyPairPem(
        val publicPem: String,
        val privatePem: String,
        val encrypted: Boolean
    )

    /**
     * Generates an RSA-2048 keypair exported as:
     * - Public: X.509 SPKI PEM ("BEGIN PUBLIC KEY")
     * - Private: PKCS#8 PEM ("BEGIN PRIVATE KEY" or PBES2 AES-256-CBC "BEGIN ENCRYPTED PRIVATE KEY")
     */
    fun generateRsaKeyPairPem(passphrase: String?): GeneratedKeyPairPem {
        val kpg = KeyPairGenerator.getInstance("RSA", bcProvider)
        kpg.initialize(2048, secureRandom)
        val pair = kpg.generateKeyPair()

        val pubWriter = StringWriter()
        JcaPEMWriter(pubWriter).use { w ->
            w.writeObject(pair.public)
        }

        val privWriter = StringWriter()
        val usePassphrase = !passphrase.isNullOrEmpty()
        JcaPEMWriter(privWriter).use { w ->
            if (usePassphrase) {
                val encryptor = JceOpenSSLPKCS8EncryptorBuilder(
                    org.bouncycastle.asn1.nist.NISTObjectIdentifiers.id_aes256_CBC
                )
                    .setProvider(bcProvider)
                    .setRandom(secureRandom)
                    .setPassword(passphrase!!.toCharArray())
                    .setIterationCount(PBKDF2_ITERATIONS)
                    .build()
                w.writeObject(JcaPKCS8Generator(pair.private, encryptor))
            } else {
                w.writeObject(JcaPKCS8Generator(pair.private, null))
            }
        }
        return GeneratedKeyPairPem(
            publicPem = pubWriter.toString(),
            privatePem = privWriter.toString(),
            encrypted = usePassphrase
        )
    }

    fun generatePassphrase(length: Int = 24): String {
        val alphabet = "abcdefghijkmnopqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789!@#$%^&*()-_=+"
        val sb = StringBuilder(length)
        repeat(length) {
            sb.append(alphabet[secureRandom.nextInt(alphabet.length)])
        }
        return sb.toString()
    }
}
