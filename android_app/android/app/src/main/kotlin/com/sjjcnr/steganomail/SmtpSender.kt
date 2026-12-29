package com.sjjcnr.steganomail

import android.util.Base64
import java.io.BufferedReader
import java.io.BufferedWriter
import java.io.File
import java.io.InputStreamReader
import java.io.OutputStreamWriter
import java.net.InetSocketAddress
import java.net.Socket
import javax.net.ssl.SSLSocket
import javax.net.ssl.SSLSocketFactory

/**
 * Lightweight SMTP over SSL (port 465) / STARTTLS (port 587) client
 * matching stego_helper.py `send_stego_email`. Sends lossless Base64 MIME attachment.
 */
object SmtpSender {
    fun sendWithAttachment(
        senderEmail: String,
        senderPassword: String,
        smtpServer: String,
        smtpPort: Int,
        receiverEmail: String,
        subject: String,
        bodyText: String,
        attachment: File,
        attachmentMime: String
    ) {
        val boundary = "----Steganomail_${System.currentTimeMillis()}"
        val cleanFrom = senderEmail.trim().replace("\r", "").replace("\n", "")
        val cleanTo = receiverEmail.trim().replace("\r", "").replace("\n", "")
        val cleanSubject = subject.trim().replace("\r", "").replace("\n", "")

        var socket: Socket = if (smtpPort == 465) {
            val ssl = SSLSocketFactory.getDefault().createSocket() as SSLSocket
            ssl.connect(InetSocketAddress(smtpServer.trim(), smtpPort), 15_000)
            ssl.soTimeout = 30_000
            ssl.startHandshake()
            ssl
        } else {
            val plain = Socket()
            plain.connect(InetSocketAddress(smtpServer.trim(), smtpPort), 15_000)
            plain.soTimeout = 30_000
            plain
        }

        try {
            var reader = BufferedReader(InputStreamReader(socket.getInputStream(), Charsets.UTF_8))
            var writer = BufferedWriter(OutputStreamWriter(socket.getOutputStream(), Charsets.UTF_8))

            expectCode(readResponse(reader), 220, "SMTP greeting")
            writeLine(writer, "EHLO steganomail.local")
            expectCode(readResponse(reader), 250, "EHLO")

            if (smtpPort != 465) {
                writeLine(writer, "STARTTLS")
                expectCode(readResponse(reader), 220, "STARTTLS")
                val tls = (SSLSocketFactory.getDefault() as SSLSocketFactory)
                    .createSocket(socket, smtpServer.trim(), smtpPort, true) as SSLSocket
                tls.soTimeout = 30_000
                tls.startHandshake()
                socket = tls
                reader = BufferedReader(InputStreamReader(socket.getInputStream(), Charsets.UTF_8))
                writer = BufferedWriter(OutputStreamWriter(socket.getOutputStream(), Charsets.UTF_8))
                writeLine(writer, "EHLO steganomail.local")
                expectCode(readResponse(reader), 250, "EHLO after STARTTLS")
            }

            // AUTH LOGIN (widely supported by Gmail App Passwords, Outlook, Proton Bridge, custom SMTP)
            writeLine(writer, "AUTH LOGIN")
            expectCode(readResponse(reader), 334, "AUTH LOGIN")
            writeLine(writer, Base64.encodeToString(cleanFrom.toByteArray(Charsets.UTF_8), Base64.NO_WRAP))
            expectCode(readResponse(reader), 334, "AUTH username")
            writeLine(writer, Base64.encodeToString(senderPassword.toByteArray(Charsets.UTF_8), Base64.NO_WRAP))
            expectCode(readResponse(reader), 235, "SMTP authentication")

            writeLine(writer, "MAIL FROM:<$cleanFrom>")
            expectCode(readResponse(reader), 250, "MAIL FROM")
            writeLine(writer, "RCPT TO:<$cleanTo>")
            val rcptCode = readResponse(reader)
            if (!rcptCode.startsWith("250") && !rcptCode.startsWith("251")) {
                throw IllegalStateException("RCPT TO rejected: $rcptCode")
            }

            writeLine(writer, "DATA")
            expectCode(readResponse(reader), 354, "DATA")

            val fileBytes = attachment.readBytes()
            val b64 = Base64.encodeToString(fileBytes, Base64.DEFAULT) // 76-char line wrapped
                .replace("\r\n", "\n")
                .replace("\n", "\r\n")

            val safeName = attachment.name.replace("\"", "").replace("\r", "").replace("\n", "")
            val msg = StringBuilder()
            msg.append("From: <$cleanFrom>\r\n")
            msg.append("To: <$cleanTo>\r\n")
            msg.append("Subject: $cleanSubject\r\n")
            msg.append("MIME-Version: 1.0\r\n")
            msg.append("Content-Type: multipart/mixed; boundary=\"$boundary\"\r\n")
            msg.append("\r\n")
            msg.append("--$boundary\r\n")
            msg.append("Content-Type: text/plain; charset=\"utf-8\"\r\n")
            msg.append("Content-Transfer-Encoding: 8bit\r\n\r\n")
            msg.append(dotStuff(bodyText.replace("\r\n", "\n").replace("\n", "\r\n")))
            msg.append("\r\n--$boundary\r\n")
            msg.append("Content-Type: $attachmentMime; name=\"$safeName\"\r\n")
            msg.append("Content-Disposition: attachment; filename=\"$safeName\"\r\n")
            msg.append("Content-Transfer-Encoding: base64\r\n\r\n")
            msg.append(b64)
            if (!b64.endsWith("\r\n")) msg.append("\r\n")
            msg.append("--$boundary--\r\n")
            msg.append(".\r\n")

            writer.write(msg.toString())
            writer.flush()
            expectCode(readResponse(reader), 250, "Message send")

            writeLine(writer, "QUIT")
            runCatching { readResponse(reader) }
        } finally {
            runCatching { socket.close() }
        }
    }

    private fun dotStuff(text: String): String =
        text.split("\r\n").joinToString("\r\n") { if (it.startsWith(".")) ".$it" else it }

    private fun writeLine(writer: BufferedWriter, line: String) {
        writer.write(line)
        writer.write("\r\n")
        writer.flush()
    }

    private fun readResponse(reader: BufferedReader): String {
        val sb = StringBuilder()
        while (true) {
            val line = reader.readLine() ?: throw IllegalStateException("SMTP connection closed unexpectedly")
            sb.append(line).append('\n')
            if (line.length >= 4 && line[3] == ' ') break
            if (line.length == 3) break
        }
        return sb.toString().trim()
    }

    private fun expectCode(response: String, expected: Int, stage: String) {
        if (!response.startsWith(expected.toString())) {
            throw IllegalStateException("$stage failed: $response")
        }
    }
}
