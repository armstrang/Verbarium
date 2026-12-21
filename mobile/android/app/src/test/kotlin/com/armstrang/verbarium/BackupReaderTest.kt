package com.armstrang.verbarium

import java.io.IOException
import java.io.InputStream
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class BackupReaderTest {
    private class Document(val length: Int) : InputStream() {
        var consumed = 0
        var closed = false
        override fun read(): Int = error("Expected buffered reads")
        override fun read(bytes: ByteArray, off: Int, len: Int): Int {
            if (consumed == length) return -1
            val n = minOf(len, length - consumed)
            bytes.fill(65, off, off + n)
            consumed += n
            return n
        }
        override fun close() { closed = true }
    }

    @Test fun stopsAtFirstExcessByte() {
        val doc = Document(Int.MAX_VALUE)
        assertEquals("large", readBackup { doc }["status"])
        assertEquals(32 * 1024 * 1024 + 1, doc.consumed)
        assertTrue(doc.closed)
    }

    @Test fun exactLimitAndUnicodeAreAccepted() {
        val doc = Document(MAX_BACKUP)
        assertEquals(MAX_BACKUP, readBackup { doc }["text"]?.length)
        assertTrue(doc.closed)
        val text = "Français • português"
        assertEquals(text, readBackup { text.byteInputStream() }["text"])
    }

    @Test fun unavailableDocumentReportsError() {
        assertEquals("error", readBackup { null }["status"])
        assertEquals("error", readBackup { throw IOException() }["status"])
    }
}
