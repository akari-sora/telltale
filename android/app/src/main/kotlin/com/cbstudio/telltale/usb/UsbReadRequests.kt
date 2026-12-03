package com.cbstudio.telltale.usb

/** Posting and stopping share one lock. Only the reader dequeues until it exits. */
internal class UsbReadRequests<R : Any>(
    private val cancel: (R) -> Unit,
    private val closeRequest: (R) -> Unit,
) {
    private val handles = LinkedHashSet<R>()
    private val pending = LinkedHashSet<R>()
    @Volatile
    var stopping = false
        private set

    @Synchronized
    fun post(create: () -> R, initialize: (R) -> Boolean, submit: (R) -> Boolean): String? {
        if (stopping) return "rx_stopped"
        val request = create()
        handles.add(request)
        if (!initialize(request)) return "rx_request_init_failed"
        return if (enqueue(request, submit)) null else "rx_queue_failed"
    }

    @Synchronized
    fun completed(request: R): Boolean = pending.remove(request)

    @Synchronized
    fun enqueue(request: R, submit: (R) -> Boolean): Boolean {
        if (stopping || request !in handles || !pending.add(request)) return false
        // A throwing platform call leaves ownership uncertain until cancellation/reap.
        if (submit(request)) return true
        pending.remove(request)
        return false
    }

    fun stop() {
        val posted = synchronized(this) {
            if (stopping) return
            stopping = true
            pending.toList()
        }
        for (request in posted) {
            try {
                cancel(request)
            } catch (_: RuntimeException) {
                // Completion or closing the fd below disposes of an outstanding request.
            }
        }
    }

    /** After worker exit, reap cancellations using one total budget for the whole pool. */
    fun release(
        clock: MonotonicClock,
        timeoutMs: Long,
        reap: (Long) -> R?,
        closeConnection: () -> Unit,
    ) {
        stop()
        val deadline = clock.nowMs() + timeoutMs
        while (pending.isNotEmpty()) {
            val remaining = deadline - clock.nowMs()
            if (remaining <= 0) break
            val request = try {
                reap(remaining)
            } catch (_: Exception) {
                null
            }
            if (request == null || !pending.remove(request)) break
        }
        // If a completion cannot be reaped, close the fd before freeing any request
        // that might still be owned by the kernel.
        val stillPending = pending.isNotEmpty()
        if (stillPending) closeConnection()
        var failure: RuntimeException? = null
        try {
            for (request in handles) {
                try {
                    closeRequest(request)
                } catch (error: RuntimeException) {
                    failure = error
                }
            }
        } finally {
            if (!stillPending) closeConnection()
        }
        handles.clear()
        pending.clear()
        failure?.let { throw it }
    }
}
