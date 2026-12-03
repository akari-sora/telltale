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
    private val background = java.util.concurrent.Executor { Thread(it).start() }

    private fun owner(
        limits: IoLimits = IoLimits(),
        release: java.util.concurrent.Executor = background,
    ): OpenPortIoOwner = OpenPortIoOwner(
        generation = 7,
        port = port,
        clock = clock,
        deliver = deliver,
        release = release,
        sink = sink,
        accessFailure = { cause },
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
        releaser.runUntil { port.closeCalls.get() == 1 }
        deliver.runUntil { sink.events.isNotEmpty() }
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
        val owner = OpenPortIoOwner(9, port, clock, deliver, background, localSink, { throw IllegalStateException() })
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
    fun `bounded idle checks allow a healthy pipe then detect revocation off the caller thread`() {
        val caller = Thread.currentThread()
        val probes = CopyOnWriteArrayList<Thread>()
        var failure: ClosureCause? = null
        val local = OpenPortIoOwner(7, port, clock, deliver, background, sink, {
            probes.add(Thread.currentThread())
            failure
        })
        owners.add(local)
        local.start()
        port.reads.add(ReadOutcome.Idle)
        port.awaitReadCalls(2)
        assertFalse(local.isClosed)
        failure = ClosureCause.PERMISSION_REVOKED
        port.reads.add(ReadOutcome.Idle)
        deliver.runUntil { sink.events.isNotEmpty() }
        assertEquals(listOf("closed:7:permissionRevoked:idle_access_check"), sink.events)
        assertEquals(2, probes.size)
        assertTrue(probes.none { it === caller })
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
        deliver.runUntil { callbacks.get() == 2 }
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
    fun `a port that throws on close keeps the slot quarantined`() {
        val throwing = object : BulkPort by port {
            override fun close() {
                port.close()
                throw IllegalStateException("already gone")
            }
        }
        val owner = OpenPortIoOwner(7, throwing, clock, deliver, background, sink, { cause }, onReleased = { released.incrementAndGet() })
        owners.add(owner)
        owner.start()
        val answers = mutableListOf<Boolean>()
        owner.close(ClosureCause.CLOSED_BY_OWNER, null) { answers.add(it) }
        deliver.runUntil { answers.isNotEmpty() }
        assertEquals(listOf(false), answers)
        assertEquals(0, released.get())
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
    fun `a withdrawal is confirmed only after the older write in its transfer has settled`() {
        // Q4, r11 row 6. The first write is already inside its transfer; the
        // second waits behind it. Withdrawing epoch 0 cancels the second at
        // once, and the confirmation waits for the first write's own result.
        val owner = owner()
        val entered = CountDownLatch(1)
        val proceed = CountDownLatch(1)
        port.onWrite = {
            entered.countDown()
            proceed.await(10, TimeUnit.SECONDS)
            it.length
        }
        val order = CopyOnWriteArrayList<String>()
        owner.write(byteArrayOf(1), 500, 0) { order.add("first:${it.disposition.code}") }
        assertTrue(entered.await(10, TimeUnit.SECONDS))
        owner.write(byteArrayOf(2), 500, 0) { order.add("second:${it.disposition.code}:${it.reason}") }
        owner.withdraw(1) { order.add("withdrawn:$it") }
        deliver.runUntil { order.isNotEmpty() }
        deliver.runAll()
        assertEquals(listOf("second:provenNotWritten:revoked"), order)
        port.onWrite = { it.length }
        proceed.countDown()
        deliver.runUntil { order.size == 3 }
        assertEquals(
            listOf("second:provenNotWritten:revoked", "first:written", "withdrawn:true"),
            order,
        )
        assertEquals(1, port.writeCalls.size)
    }

    @Test
    fun `closing confirms a withdrawal only once a started write has left its transfer`() {
        // r13 item 8. close() settles the write in its transfer as unknown at
        // once, but the writer may still be about to enter bulk OUT; the
        // withdrawal is confirmed only once the writer has returned.
        val owner = owner()
        val entered = CountDownLatch(1)
        val proceed = CountDownLatch(1)
        port.onWrite = {
            entered.countDown()
            proceed.await(10, TimeUnit.SECONDS)
            it.length
        }
        val order = CopyOnWriteArrayList<String>()
        owner.write(byteArrayOf(1), 500, 0) { order.add("first:${it.disposition.code}") }
        assertTrue(entered.await(10, TimeUnit.SECONDS))
        owner.withdraw(1) { order.add("withdrawn:$it") }
        owner.close(ClosureCause.CLOSED_BY_OWNER, null)
        deliver.runUntil { order.isNotEmpty() }
        deliver.runAll()
        assertEquals(listOf("first:partialOrUnknown"), order)
        proceed.countDown()
        deliver.runUntil { order.size == 2 }
        assertEquals(listOf("first:partialOrUnknown", "withdrawn:true"), order)
    }

    @Test
    fun `a withdrawal after closing waits for a write still in its transfer`() {
        // r13 item 8: close() has settled the write as unknown, but its
        // writer has not yet left bulk OUT.
        val owner = owner()
        val entered = CountDownLatch(1)
        val proceed = CountDownLatch(1)
        port.onWrite = {
            entered.countDown()
            proceed.await(10, TimeUnit.SECONDS)
            it.length
        }
        val order = CopyOnWriteArrayList<String>()
        owner.write(byteArrayOf(1), 500, 0) { order.add("first:${it.disposition.code}") }
        assertTrue(entered.await(10, TimeUnit.SECONDS))
        owner.close(ClosureCause.CLOSED_BY_OWNER, null)
        owner.withdraw(1) { order.add("withdrawn:$it") }
        deliver.runUntil { order.isNotEmpty() }
        deliver.runAll()
        assertEquals(listOf("first:partialOrUnknown"), order)
        proceed.countDown()
        deliver.runUntil { order.size == 2 }
        assertEquals(listOf("first:partialOrUnknown", "withdrawn:true"), order)
    }

    @Test
    fun `a write of a withdrawn epoch never reaches the port and a new one does`() {
        val owner = owner()
        val confirmed = CopyOnWriteArrayList<Boolean>()
        owner.withdraw(3) { confirmed.add(it) }
        val stale = CopyOnWriteArrayList<WriteResult>()
        owner.write(byteArrayOf(1), 500, 2) { stale.add(it) }
        val fresh = CopyOnWriteArrayList<WriteResult>()
        owner.write(byteArrayOf(2), 500, 3) { fresh.add(it) }
        deliver.runUntil { stale.isNotEmpty() && fresh.isNotEmpty() && confirmed.isNotEmpty() }
        assertEquals(listOf(true), confirmed)
        assertEquals(WriteResult(WriteDisposition.PROVEN_NOT_WRITTEN, 0, "revoked"), stale.single())
        assertEquals(WriteDisposition.WRITTEN, fresh.single().disposition)
        assertEquals(listOf(WriteCall(2, 0, 1, 500)), port.writeCalls)
    }

    @Test
    fun `a short transfer retires the pipe before any queued command`() {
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
        assertEquals(listOf(WriteCall(10, 0, 4, 500)), port.writeCalls)
        assertEquals(WriteResult(WriteDisposition.PARTIAL_OR_UNKNOWN, 2, "short_transfer"), first.single())
        assertEquals(WriteResult(WriteDisposition.PROVEN_NOT_WRITTEN, 0, "closed"), second.single())
        deliver.runUntil { sink.events.isNotEmpty() }
        assertEquals(listOf("closed:7:ioFailure:short_transfer"), sink.events)
    }

    @Test
    fun `a close after the short write reply cannot overwrite the io failure`() {
        val probing = CountDownLatch(1)
        val proceed = CountDownLatch(1)
        val local = OpenPortIoOwner(7, port, clock, deliver, background, sink, {
            probing.countDown()
            check(proceed.await(5, TimeUnit.SECONDS))
            ClosureCause.PERMISSION_REVOKED
        })
        owners.add(local)
        local.start()
        port.onWrite = { 1 }
        val first = writeResults(local, byteArrayOf(1, 2))
        try {
            assertTrue(probing.await(5, TimeUnit.SECONDS))
            deliver.runUntil { first.isNotEmpty() }
            local.close(ClosureCause.CLOSED_BY_OWNER, null)
        } finally {
            proceed.countDown()
        }
        deliver.runUntil { sink.events.isNotEmpty() }
        assertEquals(listOf("closed:7:ioFailure:short_transfer"), sink.events)
        assertEquals(WriteResult(WriteDisposition.PARTIAL_OR_UNKNOWN, 1, "short_transfer"), first.single())
    }

    @Test
    fun `write error observes OS revocation and retires the pipe`() {
        cause = ClosureCause.PERMISSION_REVOKED
        port.onWrite = { -1 }
        val local = owner()
        val first = writeResults(local, byteArrayOf(1))
        deliver.runUntil { first.isNotEmpty() }
        val second = writeResults(local, byteArrayOf(2))
        deliver.runUntil { second.isNotEmpty() }
        assertEquals(WriteResult(WriteDisposition.PROVEN_NOT_WRITTEN, 0, "closed"), second.single())
        deliver.runUntil { sink.events.isNotEmpty() }
        assertEquals(listOf("closed:7:permissionRevoked:transfer_error"), sink.events)
    }

    @Test
    fun `a still running transfer keeps the process slot after port shutdown begins`() {
        val release = ManualExecutor()
        val local = owner(IoLimits(joinTimeoutMs = 20), release = release)
        val entered = CountDownLatch(1)
        val proceed = CountDownLatch(1)
        port.onWrite = {
            entered.countDown()
            proceed.await(10, TimeUnit.SECONDS)
            1
        }
        try {
            writeResults(local, byteArrayOf(1))
            assertTrue(entered.await(10, TimeUnit.SECONDS))
            local.close(ClosureCause.CLOSED_BY_OWNER, null)
            release.runAll()
            assertEquals(0, released.get())
        } finally {
            proceed.countDown()
        }
        assertTrue(local.awaitThreads(10_000))
        release.runAll()
        assertEquals(1, released.get())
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
        val local = OpenPortIoOwner(8, localPort, clock, deliver, background, recording, { cause })
        owners.add(local)
        local.start()
        val entered = CountDownLatch(1)
        val proceed = CountDownLatch(1)
        localPort.onWrite = {
            entered.countDown()
            proceed.await(10, TimeUnit.SECONDS)
            it.length
        }
        local.write(byteArrayOf(1, 2, 3, 4), 500) { order.add("inflight:${it.disposition.code}:${it.bytesAccepted}:${it.reason}") }
        assertTrue(entered.await(10, TimeUnit.SECONDS))
        local.write(byteArrayOf(5), 500) { order.add("queued:${it.disposition.code}:${it.bytesAccepted}:${it.reason}") }
        local.close(ClosureCause.DETACHED, null)
        deliver.runAll()
        assertEquals(
            listOf(
                "queued:provenNotWritten:0:closed",
                "inflight:partialOrUnknown:0:closed_during_write",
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
        val idle = OpenPortIoOwner(5, FakePort(), clock, deliver, background, sink, { cause })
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
