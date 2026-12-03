package com.cbstudio.telltale.usb

import java.util.concurrent.Executor

/** Result of one blocking read on the bulk IN side. */
internal sealed interface ReadOutcome {
    class Data(val bytes: ByteArray) : ReadOutcome

    class Failed(val detail: String) : ReadOutcome

    /** A bounded wait expired with no completion. */
    data object Idle : ReadOutcome

    /** The port was closed while the read waited. */
    data object Stopped : ReadOutcome
}

/**
 * The claimed bulk pair. The only seam between this file and Android.
 *
 * [read] waits for one bounded completion. [stop] prevents posts and cancels queued reads.
 * [write] is one transfer call: it returns the number of bytes the operating
 * system accepted, or a negative value. [close] reaps requests and releases
 * the interface and the connection after the reader and writer have exited.
 */
internal interface BulkPort {
    fun read(): ReadOutcome

    fun write(buffer: ByteArray, offset: Int, length: Int, timeoutMs: Int): Int

    fun stop()

    fun close()
}

internal fun interface MonotonicClock {
    fun nowMs(): Long
}

/** [code] values are the names of Dart's `PipeClosureCause`. */
internal enum class ClosureCause(val code: String) {
    CLOSED_BY_OWNER("closedByOwner"),
    DETACHED("detached"),
    PERMISSION_REVOKED("permissionRevoked"),
    IO_FAILURE("ioFailure"),
}

/** [code] values are the names of Dart's `PipeWriteDisposition`. */
internal enum class WriteDisposition(val code: String) {
    PROVEN_NOT_WRITTEN("provenNotWritten"),
    WRITTEN("written"),
    PARTIAL_OR_UNKNOWN("partialOrUnknown"),
}

internal data class WriteResult(
    val disposition: WriteDisposition,
    val bytesAccepted: Int,
    val reason: String?,
) {
    companion object {
        fun notWritten(reason: String) = WriteResult(WriteDisposition.PROVEN_NOT_WRITTEN, 0, reason)

        fun unknown(accepted: Int, reason: String) =
            WriteResult(WriteDisposition.PARTIAL_OR_UNKNOWN, accepted, reason)

        fun written(accepted: Int) = WriteResult(WriteDisposition.WRITTEN, accepted, null)
    }
}

internal interface OwnerSink {
    fun onChunk(generation: Long, bytes: ByteArray)

    fun onClosed(generation: Long, cause: ClosureCause, detail: String?)
}

internal data class IoLimits(
    /** A 4,099-byte ISO-TP message plus its command line, with headroom. */
    val maxWriteBytes: Int = 4_400,
    val maxQueuedWriteBytes: Int = 4 * 4_400,
    val maxQueuedWrites: Int = 16,
    val maxWriteTimeoutMs: Int = 30_000,
    /** The same bound upstream gives its receive ring (op_usb.c line 74). */
    val maxRxQueuedBytes: Int = 1024 * 1024,
    val maxEventBytes: Int = 64 * 1024,
    val maxConsecutiveEmptyReads: Int = 64,
    val joinTimeoutMs: Long = 1_500,
)

/**
 * A command and its payload must reach the cable in the same bulk OUT transfer.
 *
 * [mayTransfer] is asked immediately before the transfer and answers null to
 * let it begin, or the reason it may not ("closed", "revoked"); a refusal is
 * proven unwritten.
 */
internal object BulkWrite {
    fun run(
        port: BulkPort,
        bytes: ByteArray,
        deadlineMs: Long,
        clock: MonotonicClock,
        mayTransfer: () -> String?,
    ): WriteResult {
        if (deadlineMs - clock.nowMs() <= 0) return WriteResult.notWritten("deadline_before_first_transfer")
        mayTransfer()?.let { return WriteResult.notWritten(it) }
        // The budget is taken once the permit is held, so waiting for it
        // cannot let bulk OUT start after the cutoff (r13 item 6).
        val left = deadlineMs - clock.nowMs()
        if (left <= 0) return WriteResult.notWritten("deadline_before_first_transfer")
        val moved = try {
            port.write(bytes, 0, bytes.size, left.coerceAtMost(Int.MAX_VALUE.toLong()).toInt())
        } catch (_: RuntimeException) {
            return WriteResult.unknown(0, "transfer_exception")
        }
        return when {
            moved == bytes.size -> WriteResult.written(moved)
            moved < 0 -> WriteResult.unknown(0, "transfer_error")
            moved == 0 -> WriteResult.unknown(0, "zero_progress")
            moved > bytes.size -> WriteResult.unknown(0, "transfer_overreport")
            else -> WriteResult.unknown(moved, "short_transfer")
        }
    }
}

/**
 * Owns one opened OpenPort: one reader thread, one writer thread, one close.
 *
 * The reader does nothing but read, because the cable discards bus frames a
 * host does not collect (upstream `docs/PROTOCOL.md` section 1). What it
 * reads waits in a byte-bounded queue for the delivery executor; if that
 * queue would overflow the pipe is closed with `rx_overflow`, so loss is
 * always visible and never silent.
 *
 * Ordering guarantee toward [sink]: every chunk and every write reply for
 * this generation is handed to [deliver] before the closure, and nothing for
 * this generation is handed over after it. [deliver] must run tasks in
 * submission order (the main looper does).
 */
internal class OpenPortIoOwner(
    val generation: Long,
    private val port: BulkPort,
    private val clock: MonotonicClock,
    private val deliver: Executor,
    private val release: Executor,
    private val sink: OwnerSink,
    private val accessFailure: () -> ClosureCause?,
    private val limits: IoLimits = IoLimits(),
    private val onReleased: (Long) -> Unit = {},
) {
    private class PendingWrite(
        val bytes: ByteArray,
        val deadlineMs: Long,
        /** The write permit it was handed over under (see [withdraw]). */
        val epoch: Long,
        val reply: (WriteResult) -> Unit,
    ) {
        var settled = false
        var transferStarted = false
    }

    // java.lang.Object on purpose: the writer thread parks on its monitor.
    @Suppress("PLATFORM_CLASS_MAPPED_TO_KOTLIN")
    private val lock = Object()
    private var started = false
    private var closed = false
    private var releaseResult: Boolean? = null
    private var workers = 0
    private var releaseOnExit = false
    private val releaseWaiters = ArrayList<(Boolean) -> Unit>()

    private val rxQueue = ArrayDeque<ByteArray>()
    private var rxQueuedBytes = 0
    private var drainScheduled = false

    private val writeQueue = ArrayDeque<PendingWrite>()
    private var queuedWriteBytes = 0
    private var inFlight: PendingWrite? = null

    /** Writes of an earlier epoch may not begin a transfer (see [withdraw]). */
    private var permitEpoch = 0L

    /** [withdraw] confirmations held until the older write in flight settles. */
    private val confirmAfterInFlight = ArrayList<() -> Unit>()

    private val reader = Thread({ runWorker(::readLoop) }, "openport-usb-rx-$generation")
    private val writer = Thread({ runWorker(::writeLoop) }, "openport-usb-tx-$generation")

    val isClosed: Boolean get() = synchronized(lock) { closed }

    fun start() {
        synchronized(lock) {
            if (started || closed) return
            started = true
            workers = 2
            reader.isDaemon = true
            writer.isDaemon = true
            reader.start()
            writer.start()
        }
    }

    private fun runWorker(loop: () -> Unit) {
        try {
            loop()
        } finally {
            val finish = synchronized(lock) {
                workers -= 1
                workers == 0 && releaseOnExit
            }
            if (finish) release.execute(::finishAfterExit)
        }
    }

    /** Both joins share one deadline. Thread.join(0) would wait forever. */
    fun awaitThreads(timeoutMs: Long): Boolean {
        val deadline = System.nanoTime() + timeoutMs * 1_000_000
        for (thread in listOf(reader, writer)) {
            val left = deadline - System.nanoTime()
            if (thread.isAlive && left > 0) {
                try {
                    thread.join(left / 1_000_000, (left % 1_000_000).toInt())
                } catch (_: InterruptedException) {
                    Thread.currentThread().interrupt()
                    return false
                }
            }
        }
        return !reader.isAlive && !writer.isAlive
    }

    fun write(bytes: ByteArray, timeoutMs: Int, epoch: Long = 0L, reply: (WriteResult) -> Unit) {
        synchronized(lock) {
            val refusal = when {
                closed || !started -> "closed"
                epoch < permitEpoch -> "revoked"
                bytes.isEmpty() -> "empty"
                bytes.size > limits.maxWriteBytes -> "oversize"
                timeoutMs !in 1..limits.maxWriteTimeoutMs -> "timeout_out_of_range"
                writeQueue.size >= limits.maxQueuedWrites -> "write_queue_full"
                queuedWriteBytes + bytes.size > limits.maxQueuedWriteBytes -> "write_queue_full"
                else -> null
            }
            if (refusal != null) {
                deliver.execute { reply(WriteResult.notWritten(refusal)) }
                return
            }
            // The deadline runs from submission: time spent queued behind
            // another write is part of what the caller agreed to wait.
            writeQueue.addLast(PendingWrite(bytes.copyOf(), clock.nowMs() + timeoutMs, epoch, reply))
            queuedWriteBytes += bytes.size
            lock.notifyAll()
        }
    }

    /**
     * Raises the write permit to [epoch] (Q4). Under the lock that admits
     * writes and starts transfers: every queued write of an earlier epoch is
     * answered as proven unwritten ("revoked"), and the one the writer has
     * taken but not begun is refused at its permit check, immediately before
     * bulk OUT. A write whose transfer may have begun is not withdrawn: it
     * went out before the revocation, and [reply] waits until it has settled
     * (r11 row 6). [reply] is posted after all of those answers; from then on
     * no write of an earlier epoch can begin a transfer or is still in one.
     */
    fun withdraw(epoch: Long, reply: (Boolean) -> Unit) {
        synchronized(lock) {
            if (epoch > permitEpoch) permitEpoch = epoch
            val revoked = writeQueue.filter { it.epoch < permitEpoch }
            writeQueue.removeAll(revoked)
            for (write in revoked) {
                queuedWriteBytes -= write.bytes.size
                settle(write, WriteResult.notWritten("revoked"))
            }
            val running = inFlight
            // Settled by close() is not left: a started writer may still be
            // in bulk OUT until it returns (r13 item 8).
            if (running != null && running.epoch < permitEpoch && (!running.settled || running.transferStarted)) {
                confirmAfterInFlight.add { reply(true) }
            } else {
                deliver.execute { reply(true) }
            }
        }
    }

    /** Caller holds [lock]: the write in flight has just been settled. */
    private fun releaseConfirmations() {
        for (confirm in confirmAfterInFlight) deliver.execute(confirm)
        confirmAfterInFlight.clear()
    }

    /**
     * Idempotent. Settles every write under the same lock that marks the
     * pipe closed: queued writes are proven unwritten, the one in flight is
     * unknown unless its first transfer had not started. The transfer's own
     * later return is then discarded by the once-guard in [settle].
     */
    fun close(cause: ClosureCause, detail: String?, whenReleased: ((Boolean) -> Unit)? = null) {
        synchronized(lock) {
            if (closed) {
                if (whenReleased != null) {
                    val result = releaseResult
                    if (result == null) releaseWaiters.add(whenReleased) else deliver.execute { whenReleased(result) }
                }
                return
            }
            closed = true
            rxQueue.clear()
            rxQueuedBytes = 0
            for (write in writeQueue) settle(write, WriteResult.notWritten("closed"))
            writeQueue.clear()
            queuedWriteBytes = 0
            inFlight?.let { write ->
                settle(
                    write,
                    if (write.transferStarted) {
                        WriteResult.unknown(0, "closed_during_write")
                    } else {
                        WriteResult.notWritten("closed")
                    },
                )
            }
            // A started write may still be about to enter bulk OUT: its
            // withdrawal is confirmed once the writer returns or the handle
            // release is confirmed (r13 item 8).
            if (inFlight?.transferStarted != true) releaseConfirmations()
            if (whenReleased != null) releaseWaiters.add(whenReleased)
            deliver.execute { sink.onClosed(generation, cause, detail) }
            lock.notifyAll()
        }
        // Off the caller's thread: the caller may be the main thread, and
        // releasing can coincide with a transfer still inside the kernel.
        release.execute {
            try {
                port.stop()
            } catch (_: RuntimeException) {
                // A failed cancel still requires worker exit and final handle cleanup.
            }
            if (awaitThreads(limits.joinTimeoutMs)) {
                finishRelease()
            } else {
                // A timed-out transfer still owns the handle. Its eventual exit
                // schedules cleanup once, without polling or opening a second owner.
                reportRelease(false)
                val exited = synchronized(lock) {
                    releaseOnExit = true
                    workers == 0
                }
                if (exited) finishAfterExit()
            }
        }
    }

    private fun finishAfterExit() {
        if (awaitThreads(limits.joinTimeoutMs)) finishRelease() else reportRelease(false)
    }

    private fun finishRelease() {
        val success = try {
            port.close()
            true
        } catch (_: RuntimeException) {
            false
        }
        if (success) onReleased(generation)
        reportRelease(success)
    }

    private fun reportRelease(success: Boolean) = synchronized(lock) {
        if (success) releaseConfirmations()
        releaseResult = success
        for (waiter in releaseWaiters) deliver.execute { waiter(success) }
        releaseWaiters.clear()
    }

    /** Caller holds [lock]. Posting inside it keeps replies ahead of the closure. */
    private fun settle(write: PendingWrite, result: WriteResult) {
        if (write.settled) return
        write.settled = true
        deliver.execute { write.reply(result) }
    }

    private fun readLoop() {
        var emptyStreak = 0
        while (!isClosed) {
            val outcome = try {
                port.read()
            } catch (_: RuntimeException) {
                ReadOutcome.Failed("read_exception")
            }
            when (outcome) {
                ReadOutcome.Idle -> {
                    safeProbe()?.let {
                        close(it, "idle_access_check")
                        return
                    }
                }
                is ReadOutcome.Stopped -> {
                    // Only close() stops the port; anything else stopping it
                    // is a failure the owner must not sit on silently.
                    if (!isClosed) close(safeProbe() ?: ClosureCause.IO_FAILURE, "read_stopped")
                    return
                }
                is ReadOutcome.Failed -> {
                    if (!isClosed) close(safeProbe() ?: ClosureCause.IO_FAILURE, outcome.detail)
                    return
                }
                is ReadOutcome.Data -> {
                    if (outcome.bytes.isEmpty()) {
                        // A failed request can surface as a zero-length
                        // completion; an endless run of them is a dead pipe.
                        emptyStreak += 1
                        if (emptyStreak >= limits.maxConsecutiveEmptyReads) {
                            close(safeProbe() ?: ClosureCause.IO_FAILURE, "rx_empty_streak")
                            return
                        }
                        continue
                    }
                    emptyStreak = 0
                    if (!enqueue(outcome.bytes)) return
                }
            }
        }
    }

    private fun enqueue(bytes: ByteArray): Boolean {
        val overflow = synchronized(lock) {
            if (closed) return false
            if (rxQueuedBytes + bytes.size > limits.maxRxQueuedBytes) {
                true
            } else {
                rxQueue.addLast(bytes)
                rxQueuedBytes += bytes.size
                if (!drainScheduled) {
                    drainScheduled = true
                    deliver.execute { drain() }
                }
                false
            }
        }
        if (overflow) {
            close(ClosureCause.IO_FAILURE, "rx_overflow")
            return false
        }
        return true
    }

    /** Yield the main looper between bounded events so teardown can run under load. */
    private fun drain() {
        val event = synchronized(lock) {
            // close() empties the queue and enqueue() refuses afterwards,
            // so a closed pipe always lands here with nothing to deliver.
            if (rxQueue.isEmpty()) {
                drainScheduled = false
                return
            }
            var size = 0
            var count = 0
            for (chunk in rxQueue) {
                if (count > 0 && size + chunk.size > limits.maxEventBytes) break
                size += chunk.size
                count += 1
            }
            val merged = ByteArray(size)
            var at = 0
            repeat(count) {
                val chunk = rxQueue.removeFirst()
                chunk.copyInto(merged, at)
                at += chunk.size
            }
            rxQueuedBytes -= size
            merged
        }
        sink.onChunk(generation, event)
        synchronized(lock) {
            if (rxQueue.isEmpty()) {
                drainScheduled = false
            } else {
                deliver.execute { drain() }
            }
        }
    }

    private fun writeLoop() {
        while (true) {
            val write = synchronized(lock) {
                while (writeQueue.isEmpty() && !closed) lock.wait(1_000)
                if (closed) return
                val next = writeQueue.removeFirst()
                queuedWriteBytes -= next.bytes.size
                inFlight = next
                next
            }
            val result = BulkWrite.run(
                port = port,
                bytes = write.bytes,
                deadlineMs = write.deadlineMs,
                clock = clock,
                mayTransfer = {
                    synchronized(lock) {
                        when {
                            closed -> "closed"
                            write.epoch < permitEpoch -> "revoked"
                            clock.nowMs() >= write.deadlineMs -> "deadline_before_first_transfer"
                            else -> {
                                write.transferStarted = true
                                null
                            }
                        }
                    }
                },
            )
            val short = result.reason == "short_transfer"
            val cause = when {
                short -> ClosureCause.IO_FAILURE
                result.disposition == WriteDisposition.PARTIAL_OR_UNKNOWN -> safeProbe() ?: ClosureCause.IO_FAILURE
                else -> null
            }
            synchronized(lock) {
                inFlight = null
                settle(write, result)
                releaseConfirmations()
                if (cause != null) close(cause, result.reason)
            }
            if (cause != null) {
                // A short transfer already proves framing loss. Recheck permission
                // after retiring it so a slow probe cannot let an owner-close win.
                if (short) safeProbe()
                return
            }
        }
    }

    private fun safeProbe(): ClosureCause? = try {
        accessFailure()
    } catch (_: RuntimeException) {
        ClosureCause.IO_FAILURE
    }
}

/**
 * The process-wide "one OpenPort, one owner" rule and the generation counter.
 *
 * Two Flutter engines can exist in one process (the phone UI and the
 * car-service engine). The slot lives outside both, so a second `open` from
 * either is refused instead of creating a second reader on the same cable.
 * A generation is consumed by every acquisition, including one whose open
 * then fails, so no number is ever handed out twice.
 */
internal class OpenPortOwnerSlot {
    private var nextGeneration = 1L
    private var held: Long? = null

    @Synchronized
    fun acquire(): Long? {
        if (held != null) return null
        val generation = nextGeneration
        nextGeneration += 1
        held = generation
        return generation
    }

    @Synchronized
    fun release(generation: Long): Boolean {
        if (held != generation) return false
        held = null
        return true
    }

    @Synchronized
    fun current(): Long? = held
}
