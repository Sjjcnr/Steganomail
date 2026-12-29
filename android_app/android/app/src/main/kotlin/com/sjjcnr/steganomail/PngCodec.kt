package com.sjjcnr.steganomail

import ar.com.hjg.pngj.ImageInfo
import ar.com.hjg.pngj.ImageLineInt
import ar.com.hjg.pngj.PngReader
import ar.com.hjg.pngj.PngWriter
import ar.com.hjg.pngj.chunks.PngChunkPLTE
import ar.com.hjg.pngj.chunks.PngChunkTRNS
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream

/**
 * Lossless non-premultiplied RGBA PNG codec backed by PNGJ.
 * Unlike Android BitmapFactory (which premultiplies alpha and can apply color/gamma conversions),
 * this preserves exact 8-bit R, G, B, A channel bytes matching Pillow's `img.convert('RGBA').tobytes()`.
 */
object PngCodec {
    data class RgbaImage(
        val width: Int,
        val height: Int,
        val pixels: ByteArray // length = width * height * 4 (row-major R, G, B, A)
    )

    fun readInfo(file: File): Pair<Int, Int> {
        FileInputStream(file).use { fis ->
            val reader = PngReader(fis)
            try {
                return reader.imgInfo.cols to reader.imgInfo.rows
            } finally {
                reader.end()
            }
        }
    }

    fun readRgba(file: File): RgbaImage {
        val bytes = file.readBytes()
        return readRgba(bytes)
    }

    fun readRgba(pngBytes: ByteArray): RgbaImage {
        ByteArrayInputStream(pngBytes).use { bais ->
            val reader = PngReader(bais)
            try {
                val info = reader.imgInfo
                val w = info.cols
                val h = info.rows
                val out = ByteArray(w * h * 4)

                val plte: PngChunkPLTE? = reader.metadata.plte
                val trns: PngChunkTRNS? = reader.metadata.trns

                val maxVal = (1 shl info.bitDepth) - 1
                var dst = 0

                for (row in 0 until h) {
                    val line = reader.readRow() as ImageLineInt
                    val scanline = line.scanline
                    when {
                        info.indexed -> {
                            val p = plte ?: error("Indexed PNG missing PLTE chunk")
                            val palAlpha = trns?.palletteAlpha
                            val rgbBuf = IntArray(3)
                            for (x in 0 until w) {
                                val idx = scanline[x]
                                p.getEntryRgb(idx, rgbBuf)
                                val a = if (palAlpha != null && idx < palAlpha.size) {
                                    palAlpha[idx] and 0xff
                                } else {
                                    255
                                }
                                out[dst++] = rgbBuf[0].toByte()
                                out[dst++] = rgbBuf[1].toByte()
                                out[dst++] = rgbBuf[2].toByte()
                                out[dst++] = a.toByte()
                            }
                        }
                        info.greyscale && info.alpha -> {
                            var s = 0
                            for (x in 0 until w) {
                                val g = scaleTo8(scanline[s++], info.bitDepth, maxVal)
                                val a = scaleTo8(scanline[s++], info.bitDepth, maxVal)
                                out[dst++] = g
                                out[dst++] = g
                                out[dst++] = g
                                out[dst++] = a
                            }
                        }
                        info.greyscale -> {
                            val trnsGray = trns?.gray
                            for (x in 0 until w) {
                                val raw = scanline[x]
                                val g = scaleTo8(raw, info.bitDepth, maxVal)
                                val a = if (trnsGray != null && raw == trnsGray) 0.toByte() else 255.toByte()
                                out[dst++] = g
                                out[dst++] = g
                                out[dst++] = g
                                out[dst++] = a
                            }
                        }
                        info.alpha -> {
                            var s = 0
                            for (x in 0 until w) {
                                out[dst++] = scaleTo8(scanline[s++], info.bitDepth, maxVal)
                                out[dst++] = scaleTo8(scanline[s++], info.bitDepth, maxVal)
                                out[dst++] = scaleTo8(scanline[s++], info.bitDepth, maxVal)
                                out[dst++] = scaleTo8(scanline[s++], info.bitDepth, maxVal)
                            }
                        }
                        else -> {
                            // RGB without alpha
                            val trnsRgb = trns?.rgb
                            var s = 0
                            for (x in 0 until w) {
                                val rr = scanline[s++]
                                val gg = scanline[s++]
                                val bb = scanline[s++]
                                val a = if (trnsRgb != null &&
                                    rr == trnsRgb[0] && gg == trnsRgb[1] && bb == trnsRgb[2]
                                ) {
                                    0.toByte()
                                } else {
                                    255.toByte()
                                }
                                out[dst++] = scaleTo8(rr, info.bitDepth, maxVal)
                                out[dst++] = scaleTo8(gg, info.bitDepth, maxVal)
                                out[dst++] = scaleTo8(bb, info.bitDepth, maxVal)
                                out[dst++] = a
                            }
                        }
                    }
                }
                return RgbaImage(w, h, out)
            } finally {
                reader.end()
            }
        }
    }

    private fun scaleTo8(value: Int, bitDepth: Int, maxVal: Int): Byte {
        if (bitDepth == 8) return (value and 0xff).toByte()
        if (bitDepth == 16) return ((value ushr 8) and 0xff).toByte()
        return ((value * 255 + maxVal / 2) / maxVal).coerceIn(0, 255).toByte()
    }

    fun writeRgba(image: RgbaImage, outFile: File) {
        val bytes = writeRgbaToBytes(image)
        FileOutputStream(outFile).use { fos ->
            fos.write(bytes)
        }
    }

    fun writeRgbaToBytes(image: RgbaImage): ByteArray {
        val info = ImageInfo(image.width, image.height, 8, true, false, false)
        val baos = ByteArrayOutputStream()
        val writer = PngWriter(baos, info)
        try {
            val rowLen = image.width * 4
            val line = ImageLineInt(info)
            val scan = line.scanline
            for (y in 0 until image.height) {
                val base = y * rowLen
                for (i in 0 until rowLen) {
                    scan[i] = image.pixels[base + i].toInt() and 0xff
                }
                writer.writeRow(line, y)
            }
            writer.end()
            return baos.toByteArray()
        } catch (e: Exception) {
            writer.close()
            throw e
        }
    }
}
