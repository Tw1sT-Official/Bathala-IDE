package com.twist.bathala_ide

import java.io.ByteArrayOutputStream
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.charset.StandardCharsets

/**
 * Spec-compliant Android Binary XML (AXML) String Pool rewriter.
 * Allows customizing application package name and display label offline on-device
 * without requiring aapt2 at runtime.
 */
object AxmlPatcher {
    private const val RES_XML_TYPE = 0x0003
    private const val RES_STRING_POOL_TYPE = 0x0001
    private const val UTF8_FLAG = 1 shl 8

    fun patch(axmlBytes: ByteArray, replacements: Map<String, String>): ByteArray {
        val buf = ByteBuffer.wrap(axmlBytes).order(ByteOrder.LITTLE_ENDIAN)
        val rootType = buf.short.toInt() and 0xFFFF
        val rootHeaderSize = buf.short.toInt() and 0xFFFF
        val rootTotalSize = buf.int

        if (rootType != RES_XML_TYPE || rootTotalSize > axmlBytes.size) {
            return axmlBytes
        }

        val spStart = rootHeaderSize
        buf.position(spStart)
        val spType = buf.short.toInt() and 0xFFFF
        val spHeaderSize = buf.short.toInt() and 0xFFFF
        val spChunkSize = buf.int

        if (spType != RES_STRING_POOL_TYPE) {
            return axmlBytes
        }

        val stringCount = buf.int
        val styleCount = buf.int
        val flags = buf.int
        val stringsStart = buf.int
        val stylesStart = buf.int
        val isUtf8 = (flags and UTF8_FLAG) != 0

        val stringOffsets = IntArray(stringCount) { buf.int }
        val styleOffsets = IntArray(styleCount) { buf.int }

        val stringsAbsStart = spStart + stringsStart
        val decodedStrings = ArrayList<String>(stringCount)

        for (i in 0 until stringCount) {
            var pos = stringsAbsStart + stringOffsets[i]
            val str = if (isUtf8) {
                // Skip UTF-16 char count
                val (_, afterChars) = readLength8(axmlBytes, pos)
                val (byteLen, dataPos) = readLength8(axmlBytes, afterChars)
                String(axmlBytes, dataPos, byteLen, StandardCharsets.UTF_8)
            } else {
                val (charLen, dataPos) = readLength16(axmlBytes, pos)
                String(axmlBytes, dataPos, charLen * 2, StandardCharsets.UTF_16LE)
            }
            decodedStrings.add(replacements[str] ?: str)
        }

        // Preserve raw style data if present
        val rawStylesBytes = if (styleCount > 0 && stylesStart > 0) {
            val stylesAbsStart = spStart + stylesStart
            val stylesEnd = spStart + spChunkSize
            axmlBytes.copyOfRange(stylesAbsStart, stylesEnd)
        } else {
            ByteArray(0)
        }

        // Re-encode string data
        val newStringOffsets = IntArray(stringCount)
        val strOut = ByteArrayOutputStream()

        for (i in 0 until stringCount) {
            newStringOffsets[i] = strOut.size()
            val s = decodedStrings[i]
            if (isUtf8) {
                val utf8 = s.toByteArray(StandardCharsets.UTF_8)
                writeLength8(strOut, s.length)
                writeLength8(strOut, utf8.size)
                strOut.write(utf8)
                strOut.write(0)
            } else {
                val utf16 = s.toByteArray(StandardCharsets.UTF_16LE)
                writeLength16(strOut, s.length)
                strOut.write(utf16)
                strOut.write(0)
                strOut.write(0)
            }
        }

        // 4-byte align string data
        while (strOut.size() % 4 != 0) {
            strOut.write(0)
        }
        val newStringsData = strOut.toByteArray()

        val newStringsStart = spHeaderSize + (stringCount * 4) + (styleCount * 4)
        val newStylesStart = if (styleCount > 0 && rawStylesBytes.isNotEmpty()) {
            newStringsStart + newStringsData.size
        } else {
            0
        }

        var newSpChunkSize = newStringsStart + newStringsData.size + rawStylesBytes.size
        val stylePad = (4 - (newSpChunkSize % 4)) % 4
        newSpChunkSize += stylePad

        val remainingStart = spStart + spChunkSize
        val remainingLen = axmlBytes.size - remainingStart
        val newRootTotalSize = rootHeaderSize + newSpChunkSize + remainingLen

        val out = ByteBuffer.allocate(newRootTotalSize).order(ByteOrder.LITTLE_ENDIAN)
        // Root header
        out.putShort(rootType.toShort())
        out.putShort(rootHeaderSize.toShort())
        out.putInt(newRootTotalSize)
        if (rootHeaderSize > 8) {
            out.put(axmlBytes, 8, rootHeaderSize - 8)
        }

        // String pool header
        out.putShort(RES_STRING_POOL_TYPE.toShort())
        out.putShort(spHeaderSize.toShort())
        out.putInt(newSpChunkSize)
        out.putInt(stringCount)
        out.putInt(styleCount)
        out.putInt(flags)
        out.putInt(newStringsStart)
        out.putInt(newStylesStart)

        for (o in newStringOffsets) out.putInt(o)
        for (o in styleOffsets) out.putInt(o)
        out.put(newStringsData)
        if (rawStylesBytes.isNotEmpty()) {
            out.put(rawStylesBytes)
        }
        repeat(stylePad) { out.put(0) }

        // Rest of AXML chunks unchanged
        out.put(axmlBytes, remainingStart, remainingLen)
        return out.array()
    }

    private fun readLength8(data: ByteArray, offset: Int): Pair<Int, Int> {
        val first = data[offset].toInt() and 0xFF
        return if ((first and 0x80) != 0) {
            val second = data[offset + 1].toInt() and 0xFF
            (((first and 0x7F) shl 8) or second) to (offset + 2)
        } else {
            first to (offset + 1)
        }
    }

    private fun readLength16(data: ByteArray, offset: Int): Pair<Int, Int> {
        val first = (data[offset].toInt() and 0xFF) or ((data[offset + 1].toInt() and 0xFF) shl 8)
        return if ((first and 0x8000) != 0) {
            val second = (data[offset + 2].toInt() and 0xFF) or ((data[offset + 3].toInt() and 0xFF) shl 8)
            (((first and 0x7FFF) shl 16) or second) to (offset + 4)
        } else {
            first to (offset + 2)
        }
    }

    private fun writeLength8(out: ByteArrayOutputStream, len: Int) {
        if (len > 0x7F) {
            out.write(((len shr 8) and 0x7F) or 0x80)
            out.write(len and 0xFF)
        } else {
            out.write(len and 0x7F)
        }
    }

    private fun writeLength16(out: ByteArrayOutputStream, len: Int) {
        if (len > 0x7FFF) {
            val hi = ((len shr 16) and 0x7FFF) or 0x8000
            val lo = len and 0xFFFF
            out.write(hi and 0xFF)
            out.write((hi shr 8) and 0xFF)
            out.write(lo and 0xFF)
            out.write((lo shr 8) and 0xFF)
        } else {
            out.write(len and 0xFF)
            out.write((len shr 8) and 0xFF)
        }
    }
}
