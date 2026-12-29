package com.sjjcnr.steganomail

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.provider.OpenableColumns
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "com.sjjcnr.steganomail/engine"
        private const val REQ_OPEN_FILE = 4101
        private const val REQ_SAVE_FILE = 4102
    }

    private val executor = Executors.newFixedThreadPool(2)
    private val mainHandler = Handler(Looper.getMainLooper())

    private var pendingPickResult: MethodChannel.Result? = null
    private var pendingPickRole: String? = null
    private var pendingSaveResult: MethodChannel.Result? = null
    private var pendingSaveSource: File? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "pickFile" -> handlePickFile(call, result)
                    "saveFile" -> handleSaveFile(call, result)
                    "shareFile" -> handleShareFile(call, result)
                    "generatePassphrase" -> {
                        val len = call.argument<Int>("length") ?: 24
                        result.success(CryptoEngine.generatePassphrase(len))
                    }
                    "symEncode" -> runAsync(result) { handleSymEncode(call) }
                    "symDecode" -> runAsync(result) { handleSymDecode(call) }
                    "asymEncode" -> runAsync(result) { handleAsymEncode(call) }
                    "asymDecode" -> runAsync(result) { handleAsymDecode(call) }
                    "generateKeyPair" -> runAsync(result) { handleGenerateKeyPair(call) }
                    "sendEmail" -> runAsync(result) { handleSendEmail(call) }
                    else -> result.notImplemented()
                }
            }
    }

    private fun runAsync(result: MethodChannel.Result, block: () -> Any?) {
        executor.execute {
            try {
                val res = block()
                mainHandler.post { result.success(res) }
            } catch (e: Exception) {
                val code = classifyErrorCode(e)
                val msg = e.message ?: e.javaClass.simpleName
                mainHandler.post { result.error(code, msg, null) }
            }
        }
    }

    private fun classifyErrorCode(e: Exception): String {
        val m = e.message ?: ""
        return when {
            m.startsWith("CAPACITY_ERROR:") -> "CAPACITY_ERROR"
            m == "INVALID_TAG" -> "INVALID_TAG"
            m == "INVALID_STEGO_STRUCTURE" -> "INVALID_STEGO_STRUCTURE"
            m == "STEGO_MEDIA_TOO_SMALL" -> "STEGO_MEDIA_TOO_SMALL"
            m == "PRIVATE_KEY_IN_PUBLIC_SLOT" -> "PRIVATE_KEY_IN_PUBLIC_SLOT"
            m == "PUBLIC_KEY_IN_PRIVATE_SLOT" -> "PUBLIC_KEY_IN_PRIVATE_SLOT"
            m == "INVALID_PUBLIC_KEY" -> "INVALID_PUBLIC_KEY"
            m == "INVALID_PRIVATE_KEY" -> "INVALID_PRIVATE_KEY"
            m == "PASSPHRASE_REQUIRED" -> "PASSPHRASE_REQUIRED"
            m == "BAD_KEY_PASSPHRASE" -> "BAD_KEY_PASSPHRASE"
            m == "RSA_DECRYPT_FAILED" -> "RSA_DECRYPT_FAILED"
            m == "INVALID_WAV_FILE" -> "INVALID_WAV_FILE"
            m == "UNSUPPORTED_WAV_FORMAT" -> "UNSUPPORTED_WAV_FORMAT"
            else -> "ENGINE_ERROR"
        }
    }

    private fun handlePickFile(call: MethodCall, result: MethodChannel.Result) {
        if (pendingPickResult != null) {
            result.error("BUSY", "Another file picker is already open.", null)
            return
        }
        val role = call.argument<String>("role") ?: "any"
        val mime = call.argument<String>("mimeType") ?: "*/*"
        val extraMimes = call.argument<List<String>>("extraMimeTypes")

        pendingPickResult = result
        pendingPickRole = role

        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = mime
            if (!extraMimes.isNullOrEmpty()) {
                putExtra(Intent.EXTRA_MIME_TYPES, extraMimes.toTypedArray())
            }
        }
        startActivityForResult(intent, REQ_OPEN_FILE)
    }

    private fun handleSaveFile(call: MethodCall, result: MethodChannel.Result) {
        if (pendingSaveResult != null) {
            result.error("BUSY", "Another save dialog is already open.", null)
            return
        }
        val sourcePath = call.argument<String>("sourcePath")
        val suggestedName = call.argument<String>("suggestedName") ?: "stego_output"
        val mimeType = call.argument<String>("mimeType") ?: "application/octet-stream"

        if (sourcePath.isNullOrEmpty()) {
            result.error("INVALID_ARG", "Missing source path.", null)
            return
        }
        val src = File(sourcePath)
        if (!src.exists()) {
            result.error("NOT_FOUND", "Output file not found.", null)
            return
        }

        pendingSaveResult = result
        pendingSaveSource = src

        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = mimeType
            putExtra(Intent.EXTRA_TITLE, suggestedName)
        }
        startActivityForResult(intent, REQ_SAVE_FILE)
    }

    private fun handleShareFile(call: MethodCall, result: MethodChannel.Result) {
        val path = call.argument<String>("path") ?: return result.error("INVALID_ARG", "Missing path", null)
        val mimeType = call.argument<String>("mimeType") ?: "application/octet-stream"
        val subject = call.argument<String>("subject") ?: "Secure Stego File"
        val file = File(path)
        if (!file.exists()) {
            result.error("NOT_FOUND", "File does not exist", null)
            return
        }
        try {
            val uri = FileProvider.getUriForFile(this, "${packageName}.fileprovider", file)
            val intent = Intent(Intent.ACTION_SEND).apply {
                type = mimeType
                putExtra(Intent.EXTRA_STREAM, uri)
                putExtra(Intent.EXTRA_SUBJECT, subject)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            startActivity(Intent.createChooser(intent, "Share lossless file (send as File/Attachment)"))
            result.success(true)
        } catch (e: Exception) {
            result.error("SHARE_ERROR", e.message, null)
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQ_OPEN_FILE) {
            val cb = pendingPickResult
            val role = pendingPickRole ?: "any"
            pendingPickResult = null
            pendingPickRole = null
            if (cb == null) return
            val uri = data?.data
            if (resultCode != Activity.RESULT_OK || uri == null) {
                cb.success(null)
                return
            }
            executor.execute {
                try {
                    val info = importUriToCache(uri, role)
                    mainHandler.post { cb.success(info) }
                } catch (e: Exception) {
                    mainHandler.post { cb.error(classifyErrorCode(e), e.message, null) }
                }
            }
        } else if (requestCode == REQ_SAVE_FILE) {
            val cb = pendingSaveResult
            val src = pendingSaveSource
            pendingSaveResult = null
            pendingSaveSource = null
            if (cb == null) return
            val uri = data?.data
            if (resultCode != Activity.RESULT_OK || uri == null || src == null) {
                cb.success(false)
                return
            }
            executor.execute {
                try {
                    contentResolver.openOutputStream(uri)?.use { out ->
                        src.inputStream().use { inp -> inp.copyTo(out) }
                    } ?: throw IllegalStateException("Could not open destination file.")
                    mainHandler.post { cb.success(true) }
                } catch (e: Exception) {
                    mainHandler.post { cb.error("SAVE_ERROR", e.message, null) }
                }
            }
        }
    }

    private fun queryDisplayName(uri: Uri): String {
        contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { c ->
            if (c.moveToFirst()) {
                val idx = c.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                if (idx >= 0) {
                    val name = c.getString(idx)
                    if (!name.isNullOrBlank()) return name
                }
            }
        }
        return uri.lastPathSegment?.substringAfterLast('/') ?: "file"
    }

    private fun importUriToCache(uri: Uri, role: String): Map<String, Any?> {
        val displayName = queryDisplayName(uri)
        val safeName = displayName.replace(Regex("[^a-zA-Z0-9._-]"), "_")
        val dir = File(cacheDir, "imports").apply { mkdirs() }
        val dst = File(dir, "${System.currentTimeMillis()}_$safeName")
        contentResolver.openInputStream(uri)?.use { inp ->
            FileOutputStream(dst).use { out -> inp.copyTo(out) }
        } ?: throw IllegalStateException("Cannot read selected file.")

        val ext = displayName.substringAfterLast('.', "").lowercase()
        val sizeBytes = dst.length()

        if (role == "image") {
            val isPngHeader = dst.inputStream().use { inp ->
                val sig = ByteArray(8)
                val n = inp.read(sig)
                n == 8 && sig[0] == 0x89.toByte() && sig[1] == 0x50.toByte() &&
                    sig[2] == 0x4E.toByte() && sig[3] == 0x47.toByte()
            }
            if (!isPngHeader) {
                dst.delete()
                throw IllegalArgumentException(
                    "Only lossless PNG images are supported (selected '$displayName' is not a PNG). Lossy formats like JPEG destroy hidden bits."
                )
            }
            val (w, h) = PngCodec.readInfo(dst)
            val totalSlots = w.toLong() * h.toLong() * 4L
            return mapOf(
                "path" to dst.absolutePath,
                "name" to displayName,
                "sizeBytes" to sizeBytes,
                "mediaType" to "image",
                "width" to w,
                "height" to h,
                "totalSlots" to totalSlots,
                "capacitySymBytes" to ((totalSlots - 32L) / 8L).coerceAtLeast(0L),
                "capacityAsymBytes" to ((totalSlots - 2080L) / 8L).coerceAtLeast(0L)
            )
        } else if (role == "audio") {
            if (ext != "wav") {
                val riff = dst.inputStream().use { inp ->
                    val sig = ByteArray(4)
                    val n = inp.read(sig)
                    n == 4 && String(sig, Charsets.US_ASCII) == "RIFF"
                }
                if (!riff) {
                    dst.delete()
                    throw IllegalArgumentException(
                        "Only lossless PCM WAV audio is supported (selected '$displayName' is not a WAV). Compressed formats like MP3 destroy hidden bits."
                    )
                }
            }
            val info = WavCodec.readInfo(dst)
            val totalSlots = info.dataBytesLength.toLong()
            return mapOf(
                "path" to dst.absolutePath,
                "name" to displayName,
                "sizeBytes" to sizeBytes,
                "mediaType" to "audio",
                "channels" to info.channels,
                "sampleRate" to info.sampleRate,
                "bitsPerSample" to info.bitsPerSample,
                "durationSeconds" to info.durationSeconds,
                "totalSlots" to totalSlots,
                "capacitySymBytes" to ((totalSlots - 32L) / 8L).coerceAtLeast(0L),
                "capacityAsymBytes" to ((totalSlots - 2080L) / 8L).coerceAtLeast(0L)
            )
        } else if (role == "public_key") {
            val content = dst.readBytes()
            CryptoEngine.validatePublicKeyPem(content)
            return mapOf(
                "path" to dst.absolutePath,
                "name" to displayName,
                "sizeBytes" to sizeBytes,
                "encrypted" to false
            )
        } else if (role == "private_key") {
            val content = dst.readBytes()
            CryptoEngine.validatePrivateKeyPem(content)
            val encrypted = content.toString(Charsets.UTF_8).contains("BEGIN ENCRYPTED PRIVATE KEY")
            return mapOf(
                "path" to dst.absolutePath,
                "name" to displayName,
                "sizeBytes" to sizeBytes,
                "encrypted" to encrypted
            )
        }

        return mapOf(
            "path" to dst.absolutePath,
            "name" to displayName,
            "sizeBytes" to sizeBytes
        )
    }

    private fun prepareOutputFile(baseName: String, ext: String): File {
        val dir = File(cacheDir, "output").apply { mkdirs() }
        val cleanBase = baseName.substringBeforeLast('.').replace(Regex("[^a-zA-Z0-9._-]"), "_")
        return File(dir, "${cleanBase}_stego.$ext")
    }

    private fun handleSymEncode(call: MethodCall): Map<String, Any> {
        val inputPath = call.argument<String>("inputPath")!!
        val originalName = call.argument<String>("originalName") ?: "cover"
        val mediaType = call.argument<String>("mediaType")!!
        val message = call.argument<String>("message")!!
        val password = call.argument<String>("password")!!

        val ext = if (mediaType == "image") "png" else "wav"
        val outFile = prepareOutputFile(originalName, ext)
        val t0 = System.nanoTime()
        val payloadBytes = if (mediaType == "image") {
            StegoEngine.symEncodeImage(File(inputPath), outFile, message, password)
        } else {
            StegoEngine.symEncodeAudio(File(inputPath), outFile, message, password)
        }
        val elapsedMs = (System.nanoTime() - t0) / 1_000_000L
        return mapOf(
            "outputPath" to outFile.absolutePath,
            "outputName" to outFile.name,
            "outputSizeBytes" to outFile.length(),
            "payloadBytes" to payloadBytes,
            "elapsedMs" to elapsedMs
        )
    }

    private fun handleSymDecode(call: MethodCall): Map<String, Any> {
        val inputPath = call.argument<String>("inputPath")!!
        val mediaType = call.argument<String>("mediaType")!!
        val password = call.argument<String>("password")!!
        val t0 = System.nanoTime()
        val message = if (mediaType == "image") {
            StegoEngine.symDecodeImage(File(inputPath), password)
        } else {
            StegoEngine.symDecodeAudio(File(inputPath), password)
        }
        val elapsedMs = (System.nanoTime() - t0) / 1_000_000L
        return mapOf(
            "message" to message,
            "elapsedMs" to elapsedMs
        )
    }

    private fun handleAsymEncode(call: MethodCall): Map<String, Any> {
        val inputPath = call.argument<String>("inputPath")!!
        val originalName = call.argument<String>("originalName") ?: "cover"
        val mediaType = call.argument<String>("mediaType")!!
        val message = call.argument<String>("message")!!
        val publicKeyPath = call.argument<String>("publicKeyPath")!!

        val ext = if (mediaType == "image") "png" else "wav"
        val outFile = prepareOutputFile(originalName, ext)
        val pubPem = File(publicKeyPath).readBytes()
        val t0 = System.nanoTime()
        val payloadBytes = if (mediaType == "image") {
            StegoEngine.asymEncodeImage(File(inputPath), outFile, message, pubPem)
        } else {
            StegoEngine.asymEncodeAudio(File(inputPath), outFile, message, pubPem)
        }
        val elapsedMs = (System.nanoTime() - t0) / 1_000_000L
        return mapOf(
            "outputPath" to outFile.absolutePath,
            "outputName" to outFile.name,
            "outputSizeBytes" to outFile.length(),
            "payloadBytes" to payloadBytes,
            "elapsedMs" to elapsedMs
        )
    }

    private fun handleAsymDecode(call: MethodCall): Map<String, Any> {
        val inputPath = call.argument<String>("inputPath")!!
        val mediaType = call.argument<String>("mediaType")!!
        val privateKeyPath = call.argument<String>("privateKeyPath")!!
        val passphrase = call.argument<String>("passphrase")

        val privPem = File(privateKeyPath).readBytes()
        val t0 = System.nanoTime()
        val message = if (mediaType == "image") {
            StegoEngine.asymDecodeImage(File(inputPath), privPem, passphrase)
        } else {
            StegoEngine.asymDecodeAudio(File(inputPath), privPem, passphrase)
        }
        val elapsedMs = (System.nanoTime() - t0) / 1_000_000L
        return mapOf(
            "message" to message,
            "elapsedMs" to elapsedMs
        )
    }

    private fun handleGenerateKeyPair(call: MethodCall): Map<String, Any> {
        val prefix = (call.argument<String>("prefix") ?: "steganomail")
            .trim()
            .replace(Regex("[^a-zA-Z0-9._-]"), "_")
            .ifEmpty { "steganomail" }
        val passphrase = call.argument<String>("passphrase")
        val pair = CryptoEngine.generateRsaKeyPairPem(passphrase)

        val dir = File(cacheDir, "keys").apply { mkdirs() }
        val pubFile = File(dir, "${prefix}_public.pem").apply { writeText(pair.publicPem, Charsets.UTF_8) }
        val privFile = File(dir, "${prefix}_private.pem").apply { writeText(pair.privatePem, Charsets.UTF_8) }

        return mapOf(
            "publicPath" to pubFile.absolutePath,
            "publicName" to pubFile.name,
            "publicPem" to pair.publicPem,
            "privatePath" to privFile.absolutePath,
            "privateName" to privFile.name,
            "privatePem" to pair.privatePem,
            "encrypted" to pair.encrypted
        )
    }

    private fun handleSendEmail(call: MethodCall): Boolean {
        val senderEmail = call.argument<String>("senderEmail")!!
        val senderPassword = call.argument<String>("senderPassword")!!
        val smtpServer = call.argument<String>("smtpServer")!!
        val smtpPort = call.argument<Int>("smtpPort") ?: 465
        val receiverEmail = call.argument<String>("receiverEmail")!!
        val subject = call.argument<String>("subject") ?: "Secure Stego Attachment"
        val bodyText = call.argument<String>("bodyText")
            ?: "Attached is a lossless media file generated by Steganomail. Download and keep it uncompressed."
        val filePath = call.argument<String>("filePath")!!
        val mime = call.argument<String>("mimeType") ?: "application/octet-stream"

        SmtpSender.sendWithAttachment(
            senderEmail = senderEmail,
            senderPassword = senderPassword,
            smtpServer = smtpServer,
            smtpPort = smtpPort,
            receiverEmail = receiverEmail,
            subject = subject,
            bodyText = bodyText,
            attachment = File(filePath),
            attachmentMime = mime
        )
        return true
    }
}
