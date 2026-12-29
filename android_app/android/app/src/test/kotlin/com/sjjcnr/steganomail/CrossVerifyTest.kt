package com.sjjcnr.steganomail

import org.junit.Assert.*
import org.junit.Test
import java.io.File

class CrossVerifyTest {
    private fun hexToBytes(hex: String): ByteArray {
        val out = ByteArray(hex.length / 2)
        for (i in out.indices) {
            out[i] = hex.substring(i * 2, i * 2 + 2).toInt(16).toByte()
        }
        return out
    }

    private fun parseJsonIntArray(json: String, key: String): IntArray {
        val rx = Regex("\"$key\"\\s*:\\s*\\[([^\\]]*)\\]")
        val body = rx.find(json)?.groupValues?.get(1) ?: error("Missing key $key")
        return body.split(",").map { it.trim() }.filter { it.isNotEmpty() }.map { it.toInt() }.toIntArray()
    }

    private fun parseJsonString(json: String, key: String): String {
        val rx = Regex("\"$key\"\\s*:\\s*\"((?:\\\\.|[^\"])*)\"")
        val raw = rx.find(json)?.groupValues?.get(1) ?: error("Missing key $key")
        // Unescape basic JSON escapes (including \uXXXX surrogate pairs)
        val sb = StringBuilder()
        var i = 0
        while (i < raw.length) {
            val c = raw[i]
            if (c == '\\' && i + 1 < raw.length) {
                when (val n = raw[i + 1]) {
                    'n' -> { sb.append('\n'); i += 2 }
                    'r' -> { sb.append('\r'); i += 2 }
                    't' -> { sb.append('\t'); i += 2 }
                    '"' -> { sb.append('"'); i += 2 }
                    '\\' -> { sb.append('\\'); i += 2 }
                    'u' -> {
                        val code = raw.substring(i + 2, i + 6).toInt(16)
                        sb.append(code.toChar())
                        i += 6
                    }
                    else -> { sb.append(n); i += 2 }
                }
            } else {
                sb.append(c)
                i++
            }
        }
        return sb.toString()
    }

    @Test
    fun selfContainedRoundtripAndTamperDetection() {
        val msg = "SecOps self-test payload with UTF-8: 🔐✨"
        val pwd = "StrongUnitPassword!42"
        val ct = CryptoEngine.encryptGcm(msg.toByteArray(Charsets.UTF_8), pwd)
        assertEquals(msg.toByteArray(Charsets.UTF_8).size + 44, ct.size)
        assertEquals(msg, CryptoEngine.decryptGcm(ct, pwd).toString(Charsets.UTF_8))

        // Wrong password -> INVALID_TAG
        try {
            CryptoEngine.decryptGcm(ct, "WrongPassword")
            fail("Expected SecurityException INVALID_TAG")
        } catch (e: SecurityException) {
            assertEquals("INVALID_TAG", e.message)
        }

        // Single bit flip -> INVALID_TAG
        val tampered = ct.copyOf()
        tampered[tampered.size - 1] = (tampered[tampered.size - 1].toInt() xor 1).toByte()
        try {
            CryptoEngine.decryptGcm(tampered, pwd)
            fail("Expected SecurityException INVALID_TAG on bit flip")
        } catch (e: SecurityException) {
            assertEquals("INVALID_TAG", e.message)
        }

        // RSA key generation + slot validation + hybrid roundtrip
        val pair = CryptoEngine.generateRsaKeyPairPem("KeyPass#123")
        assertTrue(pair.encrypted)
        val pubBytes = pair.publicPem.toByteArray(Charsets.UTF_8)
        val privBytes = pair.privatePem.toByteArray(Charsets.UTF_8)
        CryptoEngine.validatePublicKeyPem(pubBytes)
        CryptoEngine.validatePrivateKeyPem(privBytes)

        try {
            CryptoEngine.validatePublicKeyPem(privBytes)
            fail("Expected PRIVATE_KEY_IN_PUBLIC_SLOT")
        } catch (e: IllegalArgumentException) {
            assertEquals("PRIVATE_KEY_IN_PUBLIC_SLOT", e.message)
        }
        try {
            CryptoEngine.validatePrivateKeyPem(pubBytes)
            fail("Expected PUBLIC_KEY_IN_PRIVATE_SLOT")
        } catch (e: IllegalArgumentException) {
            assertEquals("PUBLIC_KEY_IN_PRIVATE_SLOT", e.message)
        }

        // Capacity overflow on tiny 4x4 PNG
        val tiny = PngCodec.RgbaImage(4, 4, ByteArray(4 * 4 * 4))
        val tmpIn = File.createTempFile("tiny_in_", ".png")
        val tmpOut = File.createTempFile("tiny_out_", ".png")
        try {
            PngCodec.writeRgba(tiny, tmpIn)
            try {
                StegoEngine.symEncodeImage(tmpIn, tmpOut, "Way too big for 4x4 PNG!", pwd)
                fail("Expected CAPACITY_ERROR")
            } catch (e: IllegalArgumentException) {
                assertTrue(e.message!!.startsWith("CAPACITY_ERROR:"))
            }
        } finally {
            tmpIn.delete()
            tmpOut.delete()
        }
    }

    @Test
    fun pythonInteropGoldenVectors() {
        val dirPath = System.getenv("STEGO_VECTORS_DIR") ?: return
        val dir = File(dirPath)
        val json = File(dir, "vectors.json").readText(Charsets.UTF_8)

        val seed = hexToBytes(parseJsonString(json, "seedHex"))
        val expectedSmall = parseJsonIntArray(json, "vSmall")
        val expectedLarge = parseJsonIntArray(json, "vLarge")
        val expectedAsym = parseJsonIntArray(json, "vAsym")

        val actualSmall = PythonRandom.getStegoIndices(120, 32, 64, seed)
        val actualLarge = PythonRandom.getStegoIndices(50000, 32, 80, seed)
        val actualAsym = PythonRandom.getStegoIndices(10000, 2080, 50, seed)

        assertArrayEquals("PRNG pool branch mismatch", expectedSmall, actualSmall)
        assertArrayEquals("PRNG HashSet branch mismatch", expectedLarge, actualLarge)
        assertArrayEquals("PRNG asymmetric offset mismatch", expectedAsym, actualAsym)

        val symMsg = parseJsonString(json, "symMsg")
        val symPwd = parseJsonString(json, "symPwd")
        val asymMsg = parseJsonString(json, "asymMsg")
        val keyPass = parseJsonString(json, "keyPass")

        // 1. Kotlin decrypts ALL 4 Python-encoded files!
        assertEquals(symMsg, StegoEngine.symDecodeImage(File(dir, "py_sym.png"), symPwd))
        assertEquals(symMsg, StegoEngine.symDecodeAudio(File(dir, "py_sym.wav"), symPwd))

        val pyEncPriv = File(dir, "py_enc_private.pem").readBytes()
        assertEquals(asymMsg, StegoEngine.asymDecodeImage(File(dir, "py_asym_enc.png"), pyEncPriv, keyPass))

        val pyPlainPriv = File(dir, "py_plain_private.pem").readBytes()
        assertEquals(asymMsg, StegoEngine.asymDecodeAudio(File(dir, "py_asym_plain.wav"), pyPlainPriv, null))

        // 2. Kotlin encodes 4 new stego files + Kotlin-generated encrypted PKCS#8 RSA keypair for Python to verify!
        StegoEngine.symEncodeImage(File(dir, "cover.png"), File(dir, "kt_sym.png"), "Encoded by Kotlin Android! 🛰️ PNG RGBA", symPwd)
        StegoEngine.symEncodeAudio(File(dir, "cover.wav"), File(dir, "kt_sym.wav"), "Encoded by Kotlin Android! 🎧 WAV PCM", symPwd)

        val ktPair = CryptoEngine.generateRsaKeyPairPem("KtGeneratedPass#99!")
        File(dir, "kt_enc_public.pem").writeText(ktPair.publicPem, Charsets.UTF_8)
        File(dir, "kt_enc_private.pem").writeText(ktPair.privatePem, Charsets.UTF_8)

        StegoEngine.asymEncodeImage(
            File(dir, "cover_rgb.png"),
            File(dir, "kt_asym.png"),
            "Hybrid secret from Kotlin using Kotlin encrypted PKCS#8 key!",
            ktPair.publicPem.toByteArray(Charsets.UTF_8)
        )
        StegoEngine.asymEncodeAudio(
            File(dir, "cover.wav"),
            File(dir, "kt_asym.wav"),
            "Hybrid WAV from Kotlin using Python public key!",
            File(dir, "py_plain_public.pem").readBytes()
        )
    }

    @Test
    fun indexedPngAndStereo1MbWavRegression() {
        val dirPath = System.getenv("STEGO_REGRESS_DIR") ?: return
        val dir = File(dirPath)
        val pwd = "w6W7kZ#8qqGeXUmd*p-VSUSB"

        // 1. 348x348 indexed PNG without tRNS (exact 348*3=1044 regression!)
        val idxNoTrnsOut = File(dir, "kt_idx_no_trns.png")
        StegoEngine.symEncodeImage(File(dir, "indexed_348_no_trns.png"), idxNoTrnsOut, "hello", pwd)
        assertEquals("hello", StegoEngine.symDecodeImage(idxNoTrnsOut, pwd))

        // 2. 348x348 indexed PNG with tRNS alpha
        val idxTrnsOut = File(dir, "kt_idx_trns.png")
        StegoEngine.symEncodeImage(File(dir, "indexed_348_trns.png"), idxTrnsOut, "hello", pwd)
        assertEquals("hello", StegoEngine.symDecodeImage(idxTrnsOut, pwd))

        // 3. Asymmetric roundtrip on 348x348 indexed PNG with encrypted PKCS#8 keypair
        val keyPass = "kBrSjnKE&7oraUt*3rZMV+9F"
        val pair = CryptoEngine.generateRsaKeyPairPem(keyPass)
        val asymIdxOut = File(dir, "kt_asym_idx.png")
        StegoEngine.asymEncodeImage(
            File(dir, "indexed_348_no_trns.png"),
            asymIdxOut,
            "mahir",
            pair.publicPem.toByteArray(Charsets.UTF_8)
        )
        assertEquals(
            "mahir",
            StegoEngine.asymDecodeImage(asymIdxOut, pair.privatePem.toByteArray(Charsets.UTF_8), keyPass)
        )

        // 4. Grayscale L & LA PNGs
        val grayLOut = File(dir, "kt_gray_l.png")
        StegoEngine.symEncodeImage(File(dir, "gray_l.png"), grayLOut, "hello gray L", pwd)
        assertEquals("hello gray L", StegoEngine.symDecodeImage(grayLOut, pwd))

        val grayLAOut = File(dir, "kt_gray_la.png")
        StegoEngine.symEncodeImage(File(dir, "gray_la.png"), grayLAOut, "hello gray LA", pwd)
        assertEquals("hello gray LA", StegoEngine.symDecodeImage(grayLAOut, pwd))

        // 5. 1MB 2ch 44100 Hz 16-bit PCM WAV with LIST/INFO chunk
        val wavOut = File(dir, "kt_1mb.wav")
        StegoEngine.symEncodeAudio(File(dir, "stereo_1mb_list.wav"), wavOut, "hello", pwd)
        assertEquals("hello", StegoEngine.symDecodeAudio(wavOut, pwd))
    }
}
