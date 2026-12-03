package com.cbstudio.telltale.usb

import org.junit.Assert.assertEquals
import org.junit.Test

class WriteLoopTest {
    private val clock = FakeClock(start = 1_000)
    private val port = FakePort()
    private val eight = byteArrayOf(1, 2, 3, 4, 5, 6, 7, 8)

    private fun run(
        bytes: ByteArray = eight,
        deadlineMs: Long = 1_500,
        mayTransfer: () -> String? = { null },
    ) = BulkWrite.run(port, bytes, deadlineMs, clock, mayTransfer)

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
    fun `a short transfer returns its confirmed prefix without submitting a suffix`() {
        script(3, 5)
        assertEquals(WriteResult(WriteDisposition.PARTIAL_OR_UNKNOWN, 3, "short_transfer"), run())
        assertEquals(listOf(WriteCall(1, 0, 8, 500)), port.writeCalls)
    }

    @Test
    fun `zero progress is bounded and reported unknown`() {
        script(0, 0, 0, 8)
        assertEquals(WriteResult(WriteDisposition.PARTIAL_OR_UNKNOWN, 0, "zero_progress"), run())
        assertEquals(1, port.writeCalls.size)
    }

    @Test
    fun `an error on the first transfer is unknown, not proven unwritten`() {
        script(-1)
        assertEquals(WriteResult(WriteDisposition.PARTIAL_OR_UNKNOWN, 0, "transfer_error"), run())
    }

    @Test
    fun `a deadline already past makes no transfer and is proven unwritten`() {
        clock.now.set(1_500)
        assertEquals(WriteResult(WriteDisposition.PROVEN_NOT_WRITTEN, 0, "deadline_before_first_transfer"), run())
        assertEquals(0, port.writeCalls.size)
    }

    @Test
    fun `the remaining time, not the original timeout, bounds each transfer`() {
        clock.now.set(1_120)
        run()
        assertEquals(listOf(380), port.writeCalls.map { it.timeoutMs })
    }

    @Test
    fun `closed before the first transfer is proven unwritten`() {
        assertEquals(WriteResult(WriteDisposition.PROVEN_NOT_WRITTEN, 0, "closed"), run(mayTransfer = { "closed" }))
        assertEquals(0, port.writeCalls.size)
    }

    @Test
    fun `the cutoff is checked again once the permit is held`() {
        // r13 item 6: time spent getting the permit must not let bulk OUT
        // start after the write's cutoff.
        assertEquals(
            WriteResult(WriteDisposition.PROVEN_NOT_WRITTEN, 0, "deadline_before_first_transfer"),
            run(mayTransfer = { clock.now.addAndGet(600); null }),
        )
        assertEquals(0, port.writeCalls.size)
    }

    @Test
    fun `a permit revoked before the first transfer makes no transfer`() {
        // Q4: the permit is checked immediately before bulk OUT.
        assertEquals(WriteResult(WriteDisposition.PROVEN_NOT_WRITTEN, 0, "revoked"), run(mayTransfer = { "revoked" }))
        assertEquals(0, port.writeCalls.size)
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
