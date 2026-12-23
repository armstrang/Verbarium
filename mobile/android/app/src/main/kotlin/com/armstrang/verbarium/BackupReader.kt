package com.armstrang.verbarium

import java.io.ByteArrayOutputStream
import java.io.InputStream

internal const val MAX_BACKUP = 32 * 1024 * 1024

/** The document provider may omit the size. Probe at most one byte past the limit. */
internal fun readBackup(open: () -> InputStream?): Map<String, String> {
    val error = mapOf("status" to "error")
    return try {
        open()?.use { stream ->
            val out = ByteArrayOutputStream()
            val chunk = ByteArray(16 * 1024)
            while (true) {
                val n = stream.read(chunk, 0, minOf(chunk.size, MAX_BACKUP - out.size() + 1))
                if (n < 0) break
                if (n == 0) return@use error
                if (out.size() + n > MAX_BACKUP) return@use mapOf("status" to "large")
                out.write(chunk, 0, n)
            }
            mapOf("status" to "ok", "text" to out.toString("UTF-8"))
        } ?: error
    } catch (_: Exception) {
        error
    }
}
