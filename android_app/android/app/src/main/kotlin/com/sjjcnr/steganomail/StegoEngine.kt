package com.sjjcnr.steganomail

import java.io.File

/**
 * Exact Kotlin port of Steganomail's `stego_helper.py` LSB steganography algorithms.
 * - Symmetric: 32-bit BE length header (slots 0..31) + key-seeded PRNG scattered AES-GCM payload.
 * - Asymmetric: 256B RSA-encrypted session key (slots 0..2047) + 32-bit BE length header
 *   (slots 2048..2079) + session_key-seeded PRNG scattered AES-GCM payload.
 */
object StegoEngine {
    const val SYM_HEADER_SLOTS = 32
    const val ASYM_RSA_SLOTS = 2048
    const val ASYM_HEADER_SLOTS = 2080

    private fun embedBits(flatData: ByteArray, indices: IntArray, payload: ByteArray) {
        var bitIndex = 0
        for (b in payload) {
            val v = b.toInt() and 0xff
            for (bitPos in 0 until 8) {
                val bit = (v ushr (7 - bitPos)) and 1
                val idx = indices[bitIndex++]
                flatData[idx] = ((flatData[idx].toInt() and 0xfe) or bit).toByte()
            }
        }
    }

    private fun extractBits(flatData: ByteArray, indices: IntArray, numBytes: Int): ByteArray {
        val out = ByteArray(numBytes)
        var bitIndex = 0
        for (byteIdx in 0 until numBytes) {
            var acc = 0
            for (bitPos in 0 until 8) {
                val idx = indices[bitIndex++]
                acc = (acc shl 1) or (flatData[idx].toInt() and 1)
            }
            out[byteIdx] = acc.toByte()
        }
        return out
    }

    private fun writeLength32(flatData: ByteArray, offset: Int, value: Int) {
        for (i in 0 until 32) {
            val bit = (value ushr (31 - i)) and 1
            flatData[offset + i] = ((flatData[offset + i].toInt() and 0xfe) or bit).toByte()
        }
    }

    private fun readLength32(flatData: ByteArray, offset: Int): Int {
        var len = 0
        for (i in 0 until 32) {
            val bit = flatData[offset + i].toInt() and 1
            len = (len shl 1) or bit
        }
        return len
    }

    private fun hideSymmetric(flatData: ByteArray, payloadBytes: ByteArray, password: String) {
        val totalSlots = flatData.size
        val payloadLen = payloadBytes.size
        val neededSlots = SYM_HEADER_SLOTS + payloadLen * 8
        if (neededSlots > totalSlots) {
            throw IllegalArgumentException(
                "CAPACITY_ERROR:needed_bytes=${neededSlots / 8}:available_bytes=${totalSlots / 8}"
            )
        }
        writeLength32(flatData, 0, payloadLen)
        val stegoSeed = CryptoEngine.deriveKey(password, CryptoEngine.STEGO_SALT)
        val indices = PythonRandom.getStegoIndices(totalSlots, SYM_HEADER_SLOTS, payloadLen * 8, stegoSeed)
        embedBits(flatData, indices, payloadBytes)
    }

    private fun revealSymmetric(flatData: ByteArray, password: String): ByteArray {
        if (flatData.size <= SYM_HEADER_SLOTS) {
            throw IllegalArgumentException("INVALID_STEGO_STRUCTURE")
        }
        val payloadLen = readLength32(flatData, 0)
        if (payloadLen <= 0 || payloadLen.toLong() * 8L > (flatData.size - SYM_HEADER_SLOTS).toLong()) {
            throw IllegalArgumentException("INVALID_STEGO_STRUCTURE")
        }
        val stegoSeed = CryptoEngine.deriveKey(password, CryptoEngine.STEGO_SALT)
        val indices = PythonRandom.getStegoIndices(flatData.size, SYM_HEADER_SLOTS, payloadLen * 8, stegoSeed)
        return extractBits(flatData, indices, payloadLen)
    }

    private fun hideAsymmetric(
        flatData: ByteArray,
        rsaEncryptedKey: ByteArray,
        aesPayload: ByteArray,
        sessionKey: ByteArray
    ) {
        if (rsaEncryptedKey.size != 256) {
            throw IllegalArgumentException("RSA key must be exactly 256 bytes (for 2048-bit key).")
        }
        val totalSlots = flatData.size
        val aesLen = aesPayload.size
        val neededSlots = ASYM_HEADER_SLOTS + aesLen * 8
        if (neededSlots > totalSlots) {
            throw IllegalArgumentException(
                "CAPACITY_ERROR:needed_bytes=${neededSlots / 8}:available_bytes=${totalSlots / 8}"
            )
        }
        val rsaIndices = IntArray(ASYM_RSA_SLOTS) { it }
        embedBits(flatData, rsaIndices, rsaEncryptedKey)
        writeLength32(flatData, ASYM_RSA_SLOTS, aesLen)
        val stegoIndices = PythonRandom.getStegoIndices(totalSlots, ASYM_HEADER_SLOTS, aesLen * 8, sessionKey)
        embedBits(flatData, stegoIndices, aesPayload)
    }

    private fun revealAsymmetricHeader(flatData: ByteArray): Pair<ByteArray, Int> {
        if (flatData.size < ASYM_HEADER_SLOTS) {
            throw IllegalArgumentException("STEGO_MEDIA_TOO_SMALL")
        }
        val rsaIndices = IntArray(ASYM_RSA_SLOTS) { it }
        val rsaEncryptedKey = extractBits(flatData, rsaIndices, 256)
        val aesLen = readLength32(flatData, ASYM_RSA_SLOTS)
        if (aesLen <= 0 || ASYM_HEADER_SLOTS.toLong() + aesLen.toLong() * 8L > flatData.size.toLong()) {
            throw IllegalArgumentException("INVALID_STEGO_STRUCTURE")
        }
        return rsaEncryptedKey to aesLen
    }

    // --- High-level file operations ---

    fun symEncodeImage(inputFile: File, outputFile: File, message: String, password: String): Int {
        val payload = CryptoEngine.encryptGcm(message.toByteArray(Charsets.UTF_8), password)
        val img = PngCodec.readRgba(inputFile)
        hideSymmetric(img.pixels, payload, password)
        PngCodec.writeRgba(img, outputFile)
        return payload.size
    }

    fun symDecodeImage(inputFile: File, password: String): String {
        val img = PngCodec.readRgba(inputFile)
        val payload = revealSymmetric(img.pixels, password)
        return CryptoEngine.decryptGcm(payload, password).toString(Charsets.UTF_8)
    }

    fun symEncodeAudio(inputFile: File, outputFile: File, message: String, password: String): Int {
        val payload = CryptoEngine.encryptGcm(message.toByteArray(Charsets.UTF_8), password)
        val wav = WavCodec.parse(inputFile)
        val data = wav.rawBytes.copyOfRange(wav.dataOffset, wav.dataOffset + wav.dataLength)
        hideSymmetric(data, payload, password)
        WavCodec.writeWithModifiedData(wav, data, outputFile)
        return payload.size
    }

    fun symDecodeAudio(inputFile: File, password: String): String {
        val wav = WavCodec.parse(inputFile)
        val data = wav.rawBytes.copyOfRange(wav.dataOffset, wav.dataOffset + wav.dataLength)
        val payload = revealSymmetric(data, password)
        return CryptoEngine.decryptGcm(payload, password).toString(Charsets.UTF_8)
    }

    fun asymEncodeImage(inputFile: File, outputFile: File, message: String, publicKeyPem: ByteArray): Int {
        val enc = CryptoEngine.encryptHybrid(message.toByteArray(Charsets.UTF_8), publicKeyPem)
        val img = PngCodec.readRgba(inputFile)
        hideAsymmetric(img.pixels, enc.rsaEncryptedKey, enc.aesPayload, enc.sessionKey)
        PngCodec.writeRgba(img, outputFile)
        return 256 + 4 + enc.aesPayload.size
    }

    fun asymDecodeImage(inputFile: File, privateKeyPem: ByteArray, passphrase: String?): String {
        val privateKey = CryptoEngine.loadPrivateKey(privateKeyPem, passphrase)
        val img = PngCodec.readRgba(inputFile)
        val (rsaKey, aesLen) = revealAsymmetricHeader(img.pixels)
        val sessionKey = try {
            CryptoEngine.decryptSessionKey(rsaKey, privateKey)
        } catch (e: Exception) {
            throw SecurityException("RSA_DECRYPT_FAILED", e)
        }
        val indices = PythonRandom.getStegoIndices(img.pixels.size, ASYM_HEADER_SLOTS, aesLen * 8, sessionKey)
        val aesPayload = extractBits(img.pixels, indices, aesLen)
        return CryptoEngine.decryptAesWithSessionKey(aesPayload, sessionKey).toString(Charsets.UTF_8)
    }

    fun asymEncodeAudio(inputFile: File, outputFile: File, message: String, publicKeyPem: ByteArray): Int {
        val enc = CryptoEngine.encryptHybrid(message.toByteArray(Charsets.UTF_8), publicKeyPem)
        val wav = WavCodec.parse(inputFile)
        val data = wav.rawBytes.copyOfRange(wav.dataOffset, wav.dataOffset + wav.dataLength)
        hideAsymmetric(data, enc.rsaEncryptedKey, enc.aesPayload, enc.sessionKey)
        WavCodec.writeWithModifiedData(wav, data, outputFile)
        return 256 + 4 + enc.aesPayload.size
    }

    fun asymDecodeAudio(inputFile: File, privateKeyPem: ByteArray, passphrase: String?): String {
        val privateKey = CryptoEngine.loadPrivateKey(privateKeyPem, passphrase)
        val wav = WavCodec.parse(inputFile)
        val data = wav.rawBytes.copyOfRange(wav.dataOffset, wav.dataOffset + wav.dataLength)
        val (rsaKey, aesLen) = revealAsymmetricHeader(data)
        val sessionKey = try {
            CryptoEngine.decryptSessionKey(rsaKey, privateKey)
        } catch (e: Exception) {
            throw SecurityException("RSA_DECRYPT_FAILED", e)
        }
        val indices = PythonRandom.getStegoIndices(data.size, ASYM_HEADER_SLOTS, aesLen * 8, sessionKey)
        val aesPayload = extractBits(data, indices, aesLen)
        return CryptoEngine.decryptAesWithSessionKey(aesPayload, sessionKey).toString(Charsets.UTF_8)
    }
}
