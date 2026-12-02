package com.cbstudio.telltale.usb

import org.junit.Assert.assertEquals
import org.junit.Test

class WriteLoopTest {
    private val clock = FakeClock(start = 1_000)
    private val port = FakePort()
    private val progress = ArrayList<Int>()
    private val eight = byteArrayOf(1, 2, 3, 4, 5, 6, 7, 8)

    private fun run(
        bytes: ByteArray = eight,
        deadlineMs: Long = 1_500,
        mayTransfer: () -> Boolean = { true },
    ) = WriteLoop.run(port, bytes, deadlineMs, clock, 3, mayTransfer) { progress.add(it) }

    private fun script(vararg returns: Int) {
        val queue = ArrayDeque(returns.toList())
        port.onWrite = { queue.removeFirst() }
    }

    @Test
    fun `a transfer that takes everything is written`() {
        assertEquals(WriteResult(WriteDisposition.WRITTEN, 8, null), run())
        // Deadline 1500 minus now 1000 leaves 500 ms for the transfer.
        assertEquals(listOf(WriteCall(1, 0, 8, 500)), port.writeCalls)
    }

    @Test
    fun `short writes continue from the accepted offset until complete`() {
        script(3, 5)
        assertEquals(WriteResult(WriteDisposition.WRITTEN, 8, null), run())
        assertEquals(listOf(WriteCall(1, 0, 8, 500), WriteCall(1, 3, 5, 500)), port.writeCalls)
        assertEquals(listOf(3, 8), progress)
    }

    @Test
    fun `zero progress is bounded and reported unknown`() {
        script(0, 0, 0, 8)
        assertEquals(WriteResult(WriteDisposition.PARTIAL_OR_UNKNOWN, 0, "zero_progress"), run())
        assertEquals(3, port.writeCalls.size)
    }

    @Test
    fun `progress resets the zero streak`() {
        script(0, 0, 4, 0, 0, 4)
        assertEquals(WriteResult(WriteDisposition.WRITTEN, 8, null), run())
    }

    @Test
    fun `an error on the first transfer is unknown, not proven unwritten`() {
        script(-1)
        assertEquals(WriteResult(WriteDisposition.PARTIAL_OR_UNKNOWN, 0, "transfer_error"), run())
    }

    @Test
    fun `an error after partial progress keeps the accepted count`() {
        script(4, -1)
        assertEquals(WriteResult(WriteDisposition.PARTIAL_OR_UNKNOWN, 4, "transfer_error"), run())
        assertEquals(2, port.writeCalls.size)
    }

    @Test
    fun `the deadline passing mid-write stops the loop as unknown`() {
        port.onWrite = {
            clock.now.set(1_500)
            3
        }
        assertEquals(WriteResult(WriteDisposition.PARTIAL_OR_UNKNOWN, 3, "deadline"), run())
        assertEquals(1, port.writeCalls.size)
    }

    @Test
    fun `a deadline already past makes no transfer and is proven unwritten`() {
        clock.now.set(1_500)
        assertEquals(WriteResult(WriteDisposition.PROVEN_NOT_WRITTEN, 0, "deadline_before_first_transfer"), run())
        assertEquals(0, port.writeCalls.size)
    }

    @Test
    fun `the remaining time, not the original timeout, bounds each transfer`() {
        port.onWrite = {
            clock.now.addAndGet(120)
            4
        }
        run()
        assertEquals(listOf(500, 380), port.writeCalls.map { it.timeoutMs })
    }

    @Test
    fun `closed before the first transfer is proven unwritten`() {
        assertEquals(WriteResult(WriteDisposition.PROVEN_NOT_WRITTEN, 0, "closed"), run(mayTransfer = { false }))
        assertEquals(0, port.writeCalls.size)
    }

    @Test
    fun `closed between transfers is unknown`() {
        script(3)
        var allowed = 1
        val result = run(mayTransfer = { allowed-- > 0 })
        assertEquals(WriteResult(WriteDisposition.PARTIAL_OR_UNKNOWN, 3, "closed_during_write"), result)
        assertEquals(1, port.writeCalls.size)
    }

    @Test
    fun `a transfer claiming more than it was given is not believed`() {
        script(9)
        assertEquals(WriteResult(WriteDisposition.PARTIAL_OR_UNKNOWN, 0, "transfer_overreport"), run())
    }

    @Test
    fun `a throwing transfer is unknown`() {
        port.onWrite = { throw IllegalStateException("closed connection") }
        assertEquals(WriteResult(WriteDisposition.PARTIAL_OR_UNKNOWN, 0, "transfer_exception"), run())
    }
}
