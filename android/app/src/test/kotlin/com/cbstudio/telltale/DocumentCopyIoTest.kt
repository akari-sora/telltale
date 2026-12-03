package com.cbstudio.telltale

import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.IOException
import java.io.InputStream
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Assert.fail
import org.junit.Test

class DocumentCopyIoTest {
    // SHA-256 test vectors published in FIPS 180-2, appendix B.1 ("abc"), and
    // the digest of the empty message (NIST CAVP SHA256ShortMsg, Len = 0).
    private val abcSha256 = "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
    private val emptySha256 = "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855"

    @Test
    fun `a stream that is handed over receives every byte`() {
        val out = ByteArrayOutputStream()
        val bytes = byteArrayOf(1, 2, 3, -1)
        assertEquals(DocumentCopyIo.Write.WRITTEN, DocumentCopyIo.write({ out }, bytes))
        assertArrayEquals(bytes, out.toByteArray())
    }

    @Test
    fun `no output stream is no copy, never a written one`() {
        assertEquals(DocumentCopyIo.Write.NO_STREAM, DocumentCopyIo.write({ null }, byteArrayOf(1)))
    }

    @Test
    fun `a failing close is reported, since a provider may store only then`() {
        val out = object : ByteArrayOutputStream() {
            override fun close() {
                throw IOException("store refused")
            }
        }
        try {
            DocumentCopyIo.write({ out }, byteArrayOf(1))
            fail("the close failure must reach the caller")
        } catch (expected: IOException) {
            // Reported, so Dart removes the document and says it failed.
        }
    }

    @Test
    fun `the digest of abc is the published vector`() {
        val digest = DocumentCopyIo.digest({ ByteArrayInputStream("abc".toByteArray()) }, 3)!!
        assertEquals(3L, digest.length)
        assertEquals(abcSha256, digest.sha256)
        assertFalse(digest.longer)
    }

    @Test
    fun `an empty document has the empty digest, which no copy matches`() {
        val digest = DocumentCopyIo.digest({ ByteArrayInputStream(ByteArray(0)) }, 4)!!
        assertEquals(0L, digest.length)
        assertEquals(emptySha256, digest.sha256)
        assertFalse(digest.longer)
    }

    @Test
    fun `a document longer than asked stops and says so`() {
        var pulled = 0
        val endless = object : InputStream() {
            override fun read(): Int = 0.also { pulled++ }
            override fun read(b: ByteArray, off: Int, len: Int): Int {
                pulled += len
                return len
            }
        }
        val digest = DocumentCopyIo.digest({ endless }, 10)!!
        assertTrue(digest.longer)
        // One buffer past the limit at most, not the whole stream.
        assertTrue(pulled <= 64 * 1024)
    }

    @Test
    fun `no input stream gives no digest`() {
        assertNull(DocumentCopyIo.digest({ null }, 1))
    }

    @Test
    fun `asking for no bytes only tells whether the document holds any`() {
        // What Dart asks before writing: a document the create screen handed
        // back with data in it is never written into.
        val held = DocumentCopyIo.digest({ ByteArrayInputStream(byteArrayOf(9, 9, 9)) }, 0)!!
        assertTrue(held.longer)
        assertEquals(0L, held.length)
        val empty = DocumentCopyIo.digest({ ByteArrayInputStream(ByteArray(0)) }, 0)!!
        assertFalse(empty.longer)
        assertEquals(emptySha256, empty.sha256)
    }

    /** A provider stream whose read blocks until the stream is closed. */
    private class BlockingInput : InputStream() {
        private val released = CountDownLatch(1)

        @Volatile
        var closes = 0

        override fun read(): Int {
            released.await()
            throw IOException("closed")
        }

        override fun read(b: ByteArray, off: Int, len: Int): Int = read()

        override fun close() {
            closes++
            released.countDown()
        }
    }

    @Test
    fun `a read blocked on a provider ends when the engine goes away`() {
        val streams = DocumentCopyIo.OpenStreams()
        val blocked = BlockingInput()
        val opened = CountDownLatch(1)
        var failure: Exception? = null
        val reader = Thread {
            try {
                DocumentCopyIo.digest({ blocked.also { opened.countDown() } }, 10, streams)
            } catch (expected: IOException) {
                failure = expected
            }
        }
        reader.start()
        assertTrue(opened.await(5, TimeUnit.SECONDS))
        streams.closeAll()
        reader.join(5_000)
        assertFalse("the read must end once its stream is closed", reader.isAlive)
        assertTrue(failure is IOException)
        assertTrue(blocked.closes >= 1)
    }

    @Test
    fun `a stream opened after the engine went away is closed and refused`() {
        val streams = DocumentCopyIo.OpenStreams()
        streams.closeAll()
        var closes = 0
        val out = object : ByteArrayOutputStream() {
            override fun close() {
                closes++
            }
        }
        try {
            DocumentCopyIo.write({ out }, byteArrayOf(1, 2), streams)
            fail("a write after the engine went away must not run")
        } catch (expected: IOException) {
            // Refused before a byte was written.
        }
        assertEquals(0, out.size())
        assertEquals(1, closes)
    }

    @Test
    fun `a finished stream is not held after its write`() {
        val streams = DocumentCopyIo.OpenStreams()
        var closes = 0
        val out = object : ByteArrayOutputStream() {
            override fun close() {
                closes++
            }
        }
        DocumentCopyIo.write({ out }, byteArrayOf(1), streams)
        streams.closeAll()
        assertEquals(1, closes)
    }

    @Test
    fun `any launch failure comes back, not only a missing screen`() {
        // A SecurityException, for one, used to leave the channel waiting for
        // an answer that never comes, refusing every later copy.
        val denied = SecurityException("denied")
        assertTrue(DocumentCopyIo.tryLaunch { throw denied } === denied)
        assertNull(DocumentCopyIo.tryLaunch { })
    }
}
