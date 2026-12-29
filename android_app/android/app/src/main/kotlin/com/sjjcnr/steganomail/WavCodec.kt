package com.sjjcnr.steganomail

import java.io.File
import java.nio.ByteBuffer
import java.nio.ByteOrder

/**
 * Lossless RIFF/WAVE PCM chunk reader/writer.
 * Preserves all metadata/header/trailing chunks byte-for-byte and exposes only the `data`
 * chunk sample bytes, matching Python's `wave` module behavior.
 */
object WavCodec {
    data class WavInfo(
        val channels: Int,
        val sampleRate: Int,
        val bitsPerSample: Int,
        val dataBytesLength: Int,
        val durationSeconds: Double
    )

    data class WavFile(
        val rawBytes: ByteArray,
        val dataOffset: Int,
        val dataLength: Int,
        val info: WavInfo
    )

    fun parse(file: File): WavFile = parse(file.readBytes())

    fun parse(bytes: ByteArray): WavFile {
        if (bytes.size < 44) {
            throw IllegalArgumentException("INVALID_WAV_FILE")
        }
        val riff = String(bytes, 0, 4, Charsets.US_ASCII)
        val wave = String(bytes, 8, 4, Charsets.US_ASCII)
        if (riff != "RIFF" || wave != "WAVE") {
            throw IllegalArgumentException("INVALID_WAV_FILE")
        }

        val bb = ByteBuffer.wrap(bytes).order(ByteOrder.LITTLE_ENDIAN)
        var pos = 12
        var channels = 0
        var sampleRate = 0
        var bitsPerSample = 0
        var audioFormat = 0
        var dataOffset = -1
        var dataLength = -1

        while (pos + 8 <= bytes.size) {
            val chunkId = String(bytes, pos, 4, Charsets.US_ASCII)
            val chunkSizeU = bb.getInt(pos + 4).toLong() and 0xffffffffL
            val chunkStart = pos + 8
            if (chunkStart + chunkSizeU > bytes.size) break
            val chunkSize = chunkSizeU.toInt()

            if (chunkId == "fmt " && chunkSize >= 16) {
                audioFormat = bb.getShort(chunkStart).toInt() and 0xffff
                channels = bb.getShort(chunkStart + 2).toInt() and 0xffff
                sampleRate = bb.getInt(chunkStart + 4)
                bitsPerSample = bb.getShort(chunkStart + 14).toInt() and 0xffff
            } else if (chunkId == "data") {
                dataOffset = chunkStart
                dataLength = chunkSize
            }

            // Chunks are padded to even byte boundaries in RIFF
            pos = chunkStart + chunkSize + (chunkSize and 1)
        }

        if (audioFormat != 1 || channels <= 0 || sampleRate <= 0 || bitsPerSample <= 0 || dataOffset < 0) {
            throw IllegalArgumentException("UNSUPPORTED_WAV_FORMAT")
        }
        val byteRate = channels.toDouble() * sampleRate.toDouble() * (bitsPerSample.toDouble() / 8.0)
        val duration = if (byteRate > 0) dataLength / byteRate else 0.0
        return WavFile(
            rawBytes = bytes,
            dataOffset = dataOffset,
            dataLength = dataLength,
            info = WavInfo(channels, sampleRate, bitsPerSample, dataLength, duration)
        )
    }

    fun readInfo(file: File): WavInfo = parse(file).info

    fun writeWithModifiedData(wav: WavFile, modifiedData: ByteArray, outFile: File) {
        require(modifiedData.size == wav.dataLength) { "Modified WAV data length mismatch" }
        val copy = wav.rawBytes.copyOf()
        System.arraycopy(modifiedData, 0, copy, wav.dataOffset, wav.dataLength)
        outFile.writeBytes(copy)
    }
}
