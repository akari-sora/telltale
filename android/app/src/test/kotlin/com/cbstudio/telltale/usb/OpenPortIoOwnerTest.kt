package com.cbstudio.telltale.usb

import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.util.concurrent.CopyOnWriteArrayList
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicInteger

class OpenPortIoOwnerTest {
    private val port = FakePort()
    private val clock = FakeClock()
    private val deliver = QueueExecutor()
    private val sink = RecordingSink()
    private val released = AtomicInteger(0)
    private var cause = ClosureCause.IO_FAILURE
    private val owners = ArrayList<OpenPortIoOwner>()

    private fun owner(
        limits: IoLimits = IoLimits(),
        release: java.util.concurrent.Executor = INLINE,
    ): OpenPortIoOwner = OpenPortIoOwner(
        generation = 7,
        port = port,
        clock = clock,
        deliver = deliver,
        release = release,
        sink = sink,
        classifyFailure = { cause },
        limits = limits,
        onReleased = { released.incrementAndGet() },
    ).also {
        owners.add(it)
        it.start()
    }

    private fun data(vararg bytes: Int) = ReadOutcome.Data(ByteArray(bytes.size) { bytes[it].toByte() })

    private fun writeResults(owner: OpenPortIoOwner, bytes: ByteArray, timeoutMs: Int = 500): CopyOnWriteArrayList<WriteResult> {
        val results = CopyOnWriteArrayList<WriteResult>()
        owner.write(bytes, timeoutMs) { results.add(it) }
        return results
    }

    @After
    fun tearDown() {
        for (owner in owners) {
            owner.close(ClosureCause.CLOSED_BY_OWNER, "teardown")
            assertTrue("threads leaked", owner.awaitThreads(10_000))
        }
    }

    @Test
    fun `chunks are delivered in order and coalesced within the event bound`() {
        val owner = owner(IoLimits(maxEventBytes = 4))
        port.reads.addAll(listOf(data(1, 2), data(3, 4), data(5)))
        port.awaitReadCalls(4)
        deliver.runAll()
        // 2+2 fills one 4-byte event; the fifth byte goes in the next.
        assertEquals(listOf("chunk:7:1,2,3,4", "chunk:7:5"), sink.events)
        assertFalse(owner.isClosed)
    }

    @Test
    fun `a chunk larger than the event bound is still delivered whole`() {
        owner(IoLimits(maxEventBytes = 2))
        port.reads.add(data(1, 2, 3))
        port.awaitReadCalls(2)
        deliver.runAll()
        assertEquals(listOf("chunk:7:1,2,3"), sink.events)
    }

    @Test
    fun `receive overflow closes the pipe instead of dropping bytes`() {
        val releaser = QueueExecutor()
        val owner = owner(IoLimits(maxRxQueuedBytes = 4), release = releaser)
        port.reads.addAll(listOf(data(1, 2, 3), data(4, 5, 6)))
        deliver.runUntil { sink.events.isNotEmpty() }
        releaser.runUntil { port.closeCalls.get() == 1 }
        // Nothing was delivered: the three queued bytes die with the pipe,
        // and the closure is what tells the listener that bytes were lost.
        assertEquals(listOf("closed:7:ioFailure:rx_overflow"), sink.events)
        assertTrue(owner.isClosed)
        assertEquals(1, port.closeCalls.get())
    }

    @Test
    fun `bytes exactly at the bound do not overflow`() {
        owner(IoLimits(maxRxQueuedBytes = 4))
        port.reads.addAll(listOf(data(1, 2), data(3, 4)))
        port.awaitReadCalls(3)
        deliver.runAll()
        assertEquals(listOf("chunk:7:1,2,3,4"), sink.events)
    }

    @Test
    fun `a read error closes with the classified cause`() {
        for (expected in listOf(ClosureCause.DETACHED, ClosureCause.PERMISSION_REVOKED, ClosureCause.IO_FAILURE)) {
            val localPort = FakePort()
            val localSink = RecordingSink()
            val releaser = QueueExecutor()
            val owner = OpenPortIoOwner(9, localPort, clock, deliver, releaser, localSink, { expected })
            owners.add(owner)
            owner.start()
            localPort.reads.add(ReadOutcome.Failed("rx_wait_failed"))
            deliver.runUntil { localSink.events.isNotEmpty() }
            releaser.runUntil { localPort.closeCalls.get() == 1 }
            assertEquals(listOf("closed:9:${expected.code}:rx_wait_failed"), localSink.events)
            assertEquals(1, localPort.closeCalls.get())
        }
    }

    @Test
    fun `a classifier that throws still closes as an io failure`() {
        val localSink = RecordingSink()
        val owner = OpenPortIoOwner(9, port, clock, deliver, INLINE, localSink, { throw IllegalStateException() })
        owners.add(owner)
        owner.start()
        port.reads.add(ReadOutcome.Failed("x"))
        deliver.runUntil { localSink.events.isNotEmpty() }
        assertEquals(listOf("closed:9:ioFailure:x"), localSink.events)
    }

    @Test
    fun `an endless run of empty reads is a failure, a short run is not`() {
        owner(IoLimits(maxConsecutiveEmptyReads = 3))
        port.reads.addAll(listOf(data(), data(), data(9)))
        port.awaitReadCalls(4)
        deliver.runAll() // the chunk is out before the pipe dies
        port.reads.addAll(listOf(data(), data(), data()))
        deliver.runUntil { sink.events.size == 2 }
        assertEquals(listOf("chunk:7:9", "closed:7:ioFailure:rx_empty_streak"), sink.events)
    }

    @Test
    fun `the port stopping on its own is reported, not ignored`() {
        owner()
        port.reads.add(ReadOutcome.Stopped)
        deliver.runUntil { sink.events.isNotEmpty() }
        assertEquals(listOf("closed:7:ioFailure:read_stopped"), sink.events)
    }

    @Test
    fun `nothing queued is delivered after close`() {
        val owner = owner()
        port.reads.add(data(1, 2))
        port.awaitReadCalls(2) // the chunk is queued, its drain task is pending
        owner.close(ClosureCause.CLOSED_BY_OWNER, null)
        deliver.runAll()
        assertEquals(listOf("closed:7:closedByOwner:null"), sink.events)
    }

    @Test
    fun `close during a blocked read ends the threads and reports the owner's cause`() {
        val owner = owner()
        port.awaitReadCalls(1)
        owner.close(ClosureCause.CLOSED_BY_OWNER, null)
        assertTrue(owner.awaitThreads(10_000))
        deliver.runAll()
        // The reader saw Stopped after close; that must not add a second closure.
        assertEquals(listOf("closed:7:closedByOwner:null"), sink.events)
    }

    @Test
    fun `double close releases once and reports once`() {
        val owner = owner()
        val callbacks = AtomicInteger(0)
        owner.close(ClosureCause.DETACHED, null) { callbacks.incrementAndGet() }
        owner.close(ClosureCause.IO_FAILURE, "second") { callbacks.incrementAndGet() }
        deliver.runAll()
        assertEquals(listOf("closed:7:detached:null"), sink.events)
        assertEquals(1, port.closeCalls.get())
        assertEquals(1, released.get())
        assertEquals(2, callbacks.get())
    }

    @Test
    fun `release happens off the closing thread and its callback waits for it`() {
        val release = ManualExecutor()
        val owner = owner(release = release)
        val callbacks = AtomicInteger(0)
        owner.close(ClosureCause.CLOSED_BY_OWNER, null) { callbacks.incrementAndGet() }
        deliver.runAll()
        assertEquals(listOf("closed:7:closedByOwner:null"), sink.events)
        assertEquals(0, port.closeCalls.get())
        assertEquals(0, released.get())
        assertEquals(0, callbacks.get())
        release.runAll()
        deliver.runAll()
        assertEquals(1, port.closeCalls.get())
        assertEquals(1, released.get())
        assertEquals(1, callbacks.get())
    }

    @Test
    fun `a port that throws on close still frees the slot`() {
        val throwing = object : BulkPort by port {
            override fun close() {
                port.close()
                throw IllegalStateException("already gone")
            }
        }
        val owner = OpenPortIoOwner(7, throwing, clock, deliver, INLINE, sink, { cause }, onReleased = { released.incrementAndGet() })
        owners.add(owner)
        owner.start()
        owner.close(ClosureCause.CLOSED_BY_OWNER, null)
        assertEquals(1, released.get())
    }

    @Test
    fun `a full write is written`() {
        val owner = owner()
        val results = writeResults(owner, byteArrayOf(1, 2, 3))
        deliver.runUntil { results.isNotEmpty() }
        assertEquals(listOf(WriteResult(WriteDisposition.WRITTEN, 3, null)), results)
        assertEquals(listOf(WriteCall(1, 0, 3, 500)), port.writeCalls)
    }

    @Test
    fun `the write deadline runs from submission`() {
        val owner = owner()
        val entered = CountDownLatch(1)
        val proceed = CountDownLatch(1)
        port.onWrite = {
            entered.countDown()
            proceed.await(10, TimeUnit.SECONDS)
            it.length
        }
        val first = writeResults(owner, byteArrayOf(1), timeoutMs = 500)
        assertTrue(entered.await(10, TimeUnit.SECONDS))
        val second = writeResults(owner, byteArrayOf(2), timeoutMs = 100)
        clock.now.addAndGet(100) // the second write's whole budget passes while it is queued
        port.onWrite = { it.length }
        proceed.countDown()
        deliver.runUntil { first.isNotEmpty() && second.isNotEmpty() }
        assertEquals(WriteDisposition.WRITTEN, first.single().disposition)
        assertEquals(WriteResult(WriteDisposition.PROVEN_NOT_WRITTEN, 0, "deadline_before_first_transfer"), second.single())
        assertEquals(1, port.writeCalls.size)
    }

    @Test
    fun `two logical writes never interleave`() {
        val owner = owner()
        val entered = CountDownLatch(1)
        val proceed = CountDownLatch(1)
        val calls = AtomicInteger(0)
        port.onWrite = {
            if (calls.getAndIncrement() == 0) {
                entered.countDown()
                proceed.await(10, TimeUnit.SECONDS)
                2 // short: the first write needs a second transfer
            } else {
                it.length
            }
        }
        val first = writeResults(owner, byteArrayOf(10, 11, 12, 13))
        assertTrue(entered.await(10, TimeUnit.SECONDS))
        val second = writeResults(owner, byteArrayOf(20, 21))
        proceed.countDown()
        deliver.runUntil { first.isNotEmpty() && second.isNotEmpty() }
        // The second write's only transfer comes after both of the first's.
        assertEquals(
            listOf(WriteCall(10, 0, 4, 500), WriteCall(10, 2, 2, 500), WriteCall(20, 0, 2, 500)),
            port.writeCalls,
        )
    }

    @Test
    fun `refused writes never reach the port`() {
        val owner = owner(IoLimits(maxWriteBytes = 4, maxQueuedWriteBytes = 4, maxWriteTimeoutMs = 1_000))
        fun reason(bytes: ByteArray, timeoutMs: Int = 500): WriteResult {
            val results = writeResults(owner, bytes, timeoutMs)
            deliver.runUntil { results.isNotEmpty() }
            return results.single()
        }
        assertEquals(WriteResult(WriteDisposition.PROVEN_NOT_WRITTEN, 0, "empty"), reason(ByteArray(0)))
        assertEquals(WriteResult(WriteDisposition.PROVEN_NOT_WRITTEN, 0, "oversize"), reason(ByteArray(5)))
        assertEquals(WriteResult(WriteDisposition.PROVEN_NOT_WRITTEN, 0, "timeout_out_of_range"), reason(ByteArray(1), 0))
        assertEquals(WriteResult(WriteDisposition.PROVEN_NOT_WRITTEN, 0, "timeout_out_of_range"), reason(ByteArray(1), 1_001))
        assertEquals(0, port.writeCalls.size)
        // The cap itself is allowed.
        assertEquals(WriteDisposition.WRITTEN, reason(ByteArray(4), 1_000).disposition)
    }

    @Test
    fun `the default write cap is 4400 bytes`() {
        val owner = owner()
        val atCap = writeResults(owner, ByteArray(4_400))
        val overCap = writeResults(owner, ByteArray(4_401))
        deliver.runUntil { atCap.isNotEmpty() && overCap.isNotEmpty() }
        assertEquals(WriteDisposition.WRITTEN, atCap.single().disposition)
        assertEquals("oversize", overCap.single().reason)
    }

    @Test
    fun `queued bytes beyond the cap are refused`() {
        val owner = owner(IoLimits(maxWriteBytes = 4, maxQueuedWriteBytes = 4))
        val entered = CountDownLatch(1)
        val proceed = CountDownLatch(1)
        port.onWrite = {
            entered.countDown()
            proceed.await(10, TimeUnit.SECONDS)
            it.length
        }
        writeResults(owner, byteArrayOf(1))
        assertTrue(entered.await(10, TimeUnit.SECONDS)) // in flight, no longer queued
        val queued = writeResults(owner, ByteArray(4))
        val refused = writeResults(owner, byteArrayOf(9))
        deliver.runUntil { refused.isNotEmpty() }
        assertEquals(WriteResult(WriteDisposition.PROVEN_NOT_WRITTEN, 0, "write_queue_full"), refused.single())
        proceed.countDown()
        deliver.runUntil { queued.isNotEmpty() }
        assertEquals(WriteDisposition.WRITTEN, queued.single().disposition)
    }

    @Test
    fun `close during a write settles it unknown before the closure and discards the late return`() {
        val owner = owner()
        val order = CopyOnWriteArrayList<String>()
        val recording = object : OwnerSink {
            override fun onChunk(generation: Long, bytes: ByteArray) = Unit

            override fun onClosed(generation: Long, cause: ClosureCause, detail: String?) {
                order.add("closed:${cause.code}")
            }
        }
        val localPort = FakePort()
        val local = OpenPortIoOwner(8, localPort, clock, deliver, INLINE, recording, { cause })
        owners.add(local)
        local.start()
        val entered = CountDownLatch(1)
        val proceed = CountDownLatch(1)
        val calls = AtomicInteger(0)
        localPort.onWrite = {
            if (calls.getAndIncrement() == 0) {
                2
            } else {
                entered.countDown()
                proceed.await(10, TimeUnit.SECONDS)
                it.length
            }
        }
        local.write(byteArrayOf(1, 2, 3, 4), 500) { order.add("inflight:${it.disposition.code}:${it.bytesAccepted}:${it.reason}") }
        assertTrue(entered.await(10, TimeUnit.SECONDS))
        local.write(byteArrayOf(5), 500) { order.add("queued:${it.disposition.code}:${it.bytesAccepted}:${it.reason}") }
        local.close(ClosureCause.DETACHED, null)
        deliver.runAll()
        assertEquals(
            listOf(
                "queued:provenNotWritten:0:closed",
                "inflight:partialOrUnknown:2:closed_during_write",
                "closed:detached",
            ),
            order,
        )
        proceed.countDown() // the transfer now "succeeds", too late to count
        assertTrue(local.awaitThreads(10_000))
        assertEquals(0, deliver.runAll())
        assertEquals(3, order.size)
        assertFalse(owner.isClosed)
    }

    @Test
    fun `a write after close is proven unwritten`() {
        val owner = owner()
        owner.close(ClosureCause.CLOSED_BY_OWNER, null)
        val results = writeResults(owner, byteArrayOf(1))
        deliver.runAll()
        assertEquals(WriteResult(WriteDisposition.PROVEN_NOT_WRITTEN, 0, "closed"), results.single())
        assertEquals(0, port.writeCalls.size)
    }

    @Test
    fun `a write before start is refused`() {
        val idle = OpenPortIoOwner(5, FakePort(), clock, deliver, INLINE, sink, { cause })
        val results = CopyOnWriteArrayList<WriteResult>()
        idle.write(byteArrayOf(1), 500) { results.add(it) }
        deliver.runAll()
        assertEquals(WriteResult(WriteDisposition.PROVEN_NOT_WRITTEN, 0, "closed"), results.single())
    }

    @Test
    fun `the owner slot allows one holder and never reuses a generation`() {
        val slot = OpenPortOwnerSlot()
        assertEquals(1L, slot.acquire())
        assertNull(slot.acquire())
        assertFalse(slot.release(2))
        assertEquals(1L, slot.current())
        assertTrue(slot.release(1))
        assertFalse(slot.release(1))
        assertEquals(2L, slot.acquire())
        slot.release(2)
        assertEquals(3L, slot.acquire())
    }
}
