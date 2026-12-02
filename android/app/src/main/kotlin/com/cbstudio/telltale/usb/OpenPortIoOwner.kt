package com.cbstudio.telltale.usb

import java.util.concurrent.Executor

/** Result of one blocking read on the bulk IN side. */
internal sealed interface ReadOutcome {
    class Data(val bytes: ByteArray) : ReadOutcome

    class Failed(val detail: String) : ReadOutcome

    /** The port was closed while the read waited. */
    data object Stopped : ReadOutcome
}

/**
 * The claimed bulk pair. The only seam between this file and Android.
 *
 * [read] blocks until bytes arrive, the pipe fails or [close] is called.
 * [write] is one transfer call: it returns the number of bytes the operating
 * system accepted, or a negative value. [close] unblocks both and releases
 * the interface and the connection.
 */
internal interface BulkPort {
    fun read(): ReadOutcome

    fun write(buffer: ByteArray, offset: Int, length: Int, timeoutMs: Int): Int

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
    val maxConsecutiveZeroProgress: Int = 3,
)

/**
 * One logical write as a loop of transfer calls.
 *
 * Bulk writes can be short, and a half-written command line desynchronises
 * the adapter's parser (bisak/openport-j2534@343fc1b5 `src/op_usb.c` lines
 * 250-281, whose loop shape this adapts), so the loop continues until every
 * byte is accepted or the deadline passes.
 *
 * What it reports is limited to what the transfer call proves:
 *  * `provenNotWritten` only when no transfer call was made at all.
 *  * A negative return is `partialOrUnknown` even on the first call with
 *    nothing accepted. Android's `bulkTransfer` returns the same negative
 *    value for a timeout as for a failure, and after a timeout the host
 *    controller may already have moved packets, so "nothing left" cannot be
 *    proven from the return value.
 *  * Zero-length progress is bounded so a pipe that accepts nothing cannot
 *    spin until the deadline.
 */
internal object WriteLoop {
    fun run(
        port: BulkPort,
        bytes: ByteArray,
        deadlineMs: Long,
        clock: MonotonicClock,
        maxConsecutiveZeroProgress: Int,
        mayTransfer: () -> Boolean,
        onProgress: (Int) -> Unit,
    ): WriteResult {
        var accepted = 0
        var transfers = 0
        var zeroStreak = 0
        while (accepted < bytes.size) {
            val left = deadlineMs - clock.nowMs()
            if (left <= 0) {
                return if (transfers == 0) WriteResult.notWritten("deadline_before_first_transfer")
                else WriteResult.unknown(accepted, "deadline")
            }
            if (!mayTransfer()) {
                return if (transfers == 0) WriteResult.notWritten("closed")
                else WriteResult.unknown(accepted, "closed_during_write")
            }
            transfers += 1
            val remaining = bytes.size - accepted
            // The platform call treats 0 as "wait forever"; `left` is at
            // least 1 here, and the clamp keeps a long deadline in range.
            val timeoutMs = left.coerceAtMost(Int.MAX_VALUE.toLong()).toInt()
            val moved = try {
                port.write(bytes, accepted, remaining, timeoutMs)
            } catch (_: RuntimeException) {
                return WriteResult.unknown(accepted, "transfer_exception")
            }
            if (moved < 0) return WriteResult.unknown(accepted, "transfer_error")
            if (moved > remaining) return WriteResult.unknown(accepted, "transfer_overreport")
            if (moved == 0) {
                zeroStreak += 1
                if (zeroStreak >= maxConsecutiveZeroProgress) {
                    return WriteResult.unknown(accepted, "zero_progress")
                }
                continue
            }
            zeroStreak = 0
            accepted += moved
            onProgress(accepted)
        }
        return WriteResult.written(accepted)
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
    private val classifyFailure: () -> ClosureCause,
    private val limits: IoLimits = IoLimits(),
    private val onReleased: (Long) -> Unit = {},
) {
    private class PendingWrite(
        val bytes: ByteArray,
        val deadlineMs: Long,
        val reply: (WriteResult) -> Unit,
    ) {
        var settled = false
        var transferStarted = false
        var accepted = 0
    }

    // java.lang.Object on purpose: the writer thread parks on its monitor.
    @Suppress("PLATFORM_CLASS_MAPPED_TO_KOTLIN")
    private val lock = Object()
    private var started = false
    private var closed = false
    private var released = false
    private val releaseWaiters = ArrayList<() -> Unit>()

    private val rxQueue = ArrayDeque<ByteArray>()
    private var rxQueuedBytes = 0
    private var drainScheduled = false

    private val writeQueue = ArrayDeque<PendingWrite>()
    private var queuedWriteBytes = 0
    private var inFlight: PendingWrite? = null

    private val reader = Thread({ readLoop() }, "openport-usb-rx-$generation")
    private val writer = Thread({ writeLoop() }, "openport-usb-tx-$generation")

    val isClosed: Boolean get() = synchronized(lock) { closed }

    fun start() {
        synchronized(lock) {
            if (started || closed) return
            started = true
        }
        reader.isDaemon = true
        writer.isDaemon = true
        reader.start()
        writer.start()
    }

    /** Test seam: waits for both threads to end. Never called on the main thread. */
    fun awaitThreads(timeoutMs: Long): Boolean {
        reader.join(timeoutMs)
        writer.join(timeoutMs)
        return !reader.isAlive && !writer.isAlive
    }

    fun write(bytes: ByteArray, timeoutMs: Int, reply: (WriteResult) -> Unit) {
        synchronized(lock) {
            val refusal = when {
                closed || !started -> "closed"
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
            writeQueue.addLast(PendingWrite(bytes.copyOf(), clock.nowMs() + timeoutMs, reply))
            queuedWriteBytes += bytes.size
            lock.notifyAll()
        }
    }

    /**
     * Idempotent. Settles every write under the same lock that marks the
     * pipe closed: queued writes are proven unwritten, the one in flight is
     * unknown unless its first transfer had not started. The transfer's own
     * later return is then discarded by the once-guard in [settle].
     */
    fun close(cause: ClosureCause, detail: String?, whenReleased: (() -> Unit)? = null) {
        synchronized(lock) {
            if (closed) {
                if (whenReleased != null) {
                    if (released) deliver.execute(whenReleased) else releaseWaiters.add(whenReleased)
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
                        WriteResult.unknown(write.accepted, "closed_during_write")
                    } else {
                        WriteResult.notWritten("closed")
                    },
                )
            }
            if (whenReleased != null) releaseWaiters.add(whenReleased)
            deliver.execute { sink.onClosed(generation, cause, detail) }
            lock.notifyAll()
        }
        // Off the caller's thread: the caller may be the main thread, and
        // releasing can coincide with a transfer still inside the kernel.
        release.execute {
            try {
                port.close()
            } catch (_: RuntimeException) {
                // Nothing further can be released; the slot is still freed.
            }
            onReleased(generation)
            synchronized(lock) {
                released = true
                for (waiter in releaseWaiters) deliver.execute(waiter)
                releaseWaiters.clear()
            }
        }
    }

    /** Caller holds [lock]. Posting inside it keeps replies ahead of the closure. */
    private fun settle(write: PendingWrite, result: WriteResult) {
        if (write.settled) return
        write.settled = true
        deliver.execute { write.reply(result) }
    }

    private fun readLoop() {
        var emptyStreak = 0
        while (true) {
            val outcome = try {
                port.read()
            } catch (_: RuntimeException) {
                ReadOutcome.Failed("read_exception")
            }
            when (outcome) {
                is ReadOutcome.Stopped -> {
                    // Only close() stops the port; anything else stopping it
                    // is a failure the owner must not sit on silently.
                    close(ClosureCause.IO_FAILURE, "read_stopped")
                    return
                }
                is ReadOutcome.Failed -> {
                    if (!isClosed) close(safeClassify(), outcome.detail)
                    return
                }
                is ReadOutcome.Data -> {
                    if (outcome.bytes.isEmpty()) {
                        // A failed request can surface as a zero-length
                        // completion; an endless run of them is a dead pipe.
                        emptyStreak += 1
                        if (emptyStreak >= limits.maxConsecutiveEmptyReads) {
                            close(ClosureCause.IO_FAILURE, "rx_empty_streak")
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

    /** Runs on [deliver]. Coalesces what queued up into bounded events. */
    private fun drain() {
        while (true) {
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
        }
    }

    private fun writeLoop() {
        while (true) {
            val write = synchronized(lock) {
                while (writeQueue.isEmpty() && !closed) lock.wait()
                if (closed) return
                val next = writeQueue.removeFirst()
                queuedWriteBytes -= next.bytes.size
                inFlight = next
                next
            }
            val result = WriteLoop.run(
                port = port,
                bytes = write.bytes,
                deadlineMs = write.deadlineMs,
                clock = clock,
                maxConsecutiveZeroProgress = limits.maxConsecutiveZeroProgress,
                mayTransfer = {
                    synchronized(lock) {
                        if (closed) false else {
                            write.transferStarted = true
                            true
                        }
                    }
                },
                onProgress = { accepted -> synchronized(lock) { write.accepted = accepted } },
            )
            synchronized(lock) {
                inFlight = null
                settle(write, result)
            }
        }
    }

    private fun safeClassify(): ClosureCause = try {
        classifyFailure()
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
