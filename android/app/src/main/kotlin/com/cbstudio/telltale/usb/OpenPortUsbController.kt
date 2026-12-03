package com.cbstudio.telltale.usb

import java.util.concurrent.Executor

/** One attached device as the host sees it: its transient name and descriptors. */
internal data class HostDevice(
    val deviceName: String,
    val snapshot: UsbDescriptorSnapshot,
    val deviceId: Int,
    val node: UsbDeviceNode?,
)

/** The kernel node distinguishes two attachments when Android reuses a USB name and id. */
internal data class UsbDeviceNode(val filesystem: Long, val inode: Long, val device: Long)

internal fun probeUsbAccess(expected: HostDevice, current: () -> HostDevice?, granted: () -> Boolean): ClosureCause? =
    try {
        val attached = current()
        when {
            attached == null -> ClosureCause.DETACHED
            attached.node == null -> ClosureCause.IO_FAILURE
            attached != expected -> ClosureCause.DETACHED
            !granted() -> ClosureCause.PERMISSION_REVOKED
            else -> null
        }
    } catch (_: Exception) {
        ClosureCause.IO_FAILURE
    }

internal sealed interface HostOpen {
    class Opened(val port: BulkPort) : HostOpen

    /** [reason] is a stable wire code such as `openFailed` or `claimFailed`. */
    class Failed(val reason: String, val detail: String? = null, val released: Boolean = true) : HostOpen
}

/**
 * Everything the channel logic needs from Android, and nothing else. The
 * production implementation is `AndroidUsbHost`; tests use a fake.
 */
internal interface UsbHost {
    fun isAvailable(): Boolean

    fun devices(): List<HostDevice>

    fun accessFailure(expected: HostDevice): ClosureCause?

    /**
     * Shows the system dialog. [onResult] receives the token carried by the
     * result broadcast, on the main thread. Returns the handle that removes
     * the result receiver, or null when the request could not be started.
     */
    fun requestPermission(expected: HostDevice, token: String, onResult: (String?) -> Unit): ReleaseOnce?

    /** Blocking; never called on the main thread. */
    fun open(expected: HostDevice, match: MatchResult.Match): HostOpen

    /**
     * Starts reporting attach and detach, on the main thread, for the rest of
     * the process. A null name means "some device, name unknown".
     */
    fun watchAttachment(onChanged: (String?) -> Unit)
}

internal fun interface Scheduler {
    /** Runs [task] on the main thread after [delayMs]; the result cancels it. */
    fun schedule(delayMs: Long, task: () -> Unit): () -> Unit
}

internal interface ChannelReply {
    fun success(result: Map<String, Any?>)

    fun error(code: String, message: String)

    fun notImplemented()
}

internal class BadArguments(val detail: String) : Exception(detail)

/**
 * Allowlist parsing of channel arguments. Every key is named, every type is
 * checked, and an unknown key is a refusal: a caller that sends something
 * this side does not understand is not guessed at.
 */
internal class ChannelArguments(raw: Any?, allowed: Set<String>) {
    private val map: Map<*, *>

    init {
        map = when (raw) {
            null -> emptyMap<Any?, Any?>()
            is Map<*, *> -> raw
            else -> throw BadArguments("arguments_not_a_map")
        }
        for (key in map.keys) {
            if (key !is String || key !in allowed) throw BadArguments("unknown_key")
        }
        for (key in allowed) {
            if (!map.containsKey(key)) throw BadArguments("missing_$key")
        }
    }

    fun string(key: String, maxLength: Int = 255): String {
        val value = map[key] as? String ?: throw BadArguments("${key}_not_a_string")
        if (value.isEmpty() || value.length > maxLength) throw BadArguments("${key}_length")
        return value
    }

    /** The standard codec sends a Dart int as Int or Long depending on size. */
    fun long(key: String, range: LongRange): Long {
        val value = when (val raw = map[key]) {
            is Int -> raw.toLong()
            is Long -> raw
            else -> throw BadArguments("${key}_not_an_integer")
        }
        if (value !in range) throw BadArguments("${key}_out_of_range")
        return value
    }

    fun bytes(key: String): ByteArray = map[key] as? ByteArray ?: throw BadArguments("${key}_not_bytes")

    fun identity(): DeviceIdentity = DeviceIdentity(
        deviceName = string("deviceName"),
        vendorId = long("vendorId", 0L..0xFFFFL).toInt(),
        productId = long("productId", 0L..0xFFFFL).toInt(),
    )

    companion object {
        val IDENTITY_KEYS = setOf("deviceName", "vendorId", "productId")
    }
}

/**
 * Process-wide USB state shared by every Flutter engine: the permission
 * gate, the single-owner slot and the one open pipe.
 *
 * Main-thread confined. Every entry point is a channel call, a broadcast or
 * a task posted to [main]; blocking work goes to [io] and [release].
 */
internal class OpenPortUsbProcess(
    private val host: UsbHost,
    private val clock: MonotonicClock,
    private val main: Executor,
    private val io: Executor,
    private val release: Executor,
    private val scheduler: Scheduler,
    private val newToken: () -> String,
    private val limits: IoLimits = IoLimits(),
    private val permissionTimeoutMs: Long = 120_000,
) {
    private class Active(val owner: OpenPortIoOwner, val endpoint: OpenPortUsbEndpoint, val deviceName: String)

    private data class Candidate(val device: HostDevice, val match: MatchResult.Match)

    private class Opening(val endpoint: OpenPortUsbEndpoint, val deviceName: String, val subscription: String) {
        var cancelled: String? = null
    }

    val gate = UsbPermissionGate()
    val slot = OpenPortOwnerSlot()
    private var active: Active? = null

    /** The engine that held the cable last: its reply history is its own. */
    private var lastOwner: OpenPortUsbEndpoint? = null
    private var opening: Opening? = null
    private var watching = false
    private var permissionOwner: Pair<OpenPortUsbEndpoint, String>? = null

    private fun ensureWatching(reply: ChannelReply): Boolean {
        if (watching) return true
        try {
            host.watchAttachment(::onAttachmentChanged)
        } catch (_: RuntimeException) {
            reply.success(status("openFailed", "attachment_watch_failed"))
            return false
        }
        watching = true
        return true
    }

    private fun onAttachmentChanged(deviceName: String?) {
        if (deviceName == null) {
            gate.onAllAttachmentsChanged()?.deliver()
        } else {
            gate.onAttachmentChanged(deviceName)?.deliver()
        }
        opening?.let { if (deviceName == null || it.deviceName == deviceName) it.cancelled = it.cancelled ?: "detached" }
        active?.let {
            if (deviceName == null || it.deviceName == deviceName) {
                it.owner.close(ClosureCause.DETACHED, null)
            }
        }
    }

    fun listCandidates(reply: ChannelReply) {
        if (!host.isAvailable()) return reply.success(status(USB_HOST_UNAVAILABLE))
        if (!ensureWatching(reply)) return
        // Only OpenPort-family ids cross the channel. What else is plugged
        // into the phone is none of this feature's business.
        val candidates = host.devices()
            .filter { OpenPortDeviceMatcher.isOpenPortFamily(it.snapshot.vendorId, it.snapshot.productId) }
            .take(MAX_CANDIDATES)
            .map { device ->
                mapOf(
                    "deviceName" to device.deviceName,
                    "vendorId" to device.snapshot.vendorId,
                    "productId" to device.snapshot.productId,
                    "verdict" to when (val verdict = OpenPortDeviceMatcher.match(device.snapshot)) {
                        is MatchResult.Match -> VERDICT_OPENPORT
                        is MatchResult.Refused -> verdict.reason.code
                    },
                )
            }
        reply.success(mapOf("status" to "ok", "candidates" to candidates))
    }

    /** Resolves [identity] to a claimable device, or answers [reply] with the refusal. */
    private fun resolve(identity: DeviceIdentity, reply: ChannelReply): Candidate? {
        if (!host.isAvailable()) {
            reply.success(status(USB_HOST_UNAVAILABLE))
            return null
        }
        if (!ensureWatching(reply)) return null
        // Looked up by the exact name the user chose. "The first OpenPort"
        // is never a substitute when that one is gone.
        val device = try {
            host.devices().singleOrNull { it.deviceName == identity.deviceName }
        } catch (_: RuntimeException) {
            gate.discardGrant(identity.deviceName)
            reply.success(status("platformError", "device_probe_failed"))
            return null
        }
        if (device == null) {
            gate.discardGrant(identity.deviceName)
            reply.success(status("deviceNotFound"))
            return null
        }
        if (device.snapshot.vendorId != identity.vendorId || device.snapshot.productId != identity.productId) {
            gate.discardGrant(identity.deviceName)
            reply.success(status("identityMismatch"))
            return null
        }
        if (device.node == null || device.deviceId < 0) {
            gate.discardGrant(identity.deviceName)
            reply.success(status("deviceChanged", "attachment_unverifiable"))
            return null
        }
        return when (val verdict = OpenPortDeviceMatcher.match(device.snapshot)) {
            is MatchResult.Match -> Candidate(device, verdict)
            is MatchResult.Refused -> {
                gate.discardGrant(identity.deviceName)
                reply.success(status(verdict.reason.code))
                null
            }
        }
    }

    fun requestPermission(endpoint: OpenPortUsbEndpoint, identity: DeviceIdentity, reply: ChannelReply) {
        val device = resolve(identity, reply)?.device ?: return
        val token = newToken()
        var receiver: ReleaseOnce? = null
        var cancelTimeout: () -> Unit = {}
        var resolved = false
        val begin = gate.begin(device, token) { outcome ->
            permissionOwner = null
            resolved = true
            receiver?.release()
            cancelTimeout()
            reply.success(status(outcome.code))
        }
        if (begin is UsbPermissionGate.Begin.Busy) {
            return reply.success(status("permissionRequestPending"))
        }
        permissionOwner = endpoint to token
        cancelTimeout = scheduler.schedule(permissionTimeoutMs) { gate.onTimeout(token)?.deliver() }
        receiver = try {
            host.requestPermission(device, token) { carried ->
                gate.onResult(carried) {
                    when (probe(it)) {
                        null -> PermissionOutcome.GRANTED
                        ClosureCause.DETACHED -> PermissionOutcome.DETACHED
                        ClosureCause.PERMISSION_REVOKED -> PermissionOutcome.DENIED
                        else -> PermissionOutcome.FAILED
                    }
                }?.deliver()
            }
        } catch (_: RuntimeException) {
            null
        }
        // A result that arrived before the handle existed could not release it.
        if (resolved) receiver?.release()
        if (receiver == null && !resolved) {
            permissionOwner = null
            gate.abandon(token)
            cancelTimeout()
            reply.success(status("permissionRequestFailed"))
        }
    }

    private fun probe(device: HostDevice): ClosureCause? = try {
        host.accessFailure(device)
    } catch (_: RuntimeException) {
        ClosureCause.IO_FAILURE
    }

    private fun refusal(device: HostDevice): String? {
        val access = probe(device)
        if (access == ClosureCause.IO_FAILURE || access == ClosureCause.DETACHED) {
            gate.discardGrant(device.deviceName)
            return if (access == ClosureCause.DETACHED) "detached" else "platformError"
        }
        return gate.authorizeOpen(device, access == null).takeUnless { it == OpenAuthorization.AUTHORIZED }?.code
    }

    fun open(endpoint: OpenPortUsbEndpoint, identity: DeviceIdentity, subscription: String, reply: ChannelReply) {
        val (device, match) = resolve(identity, reply) ?: return
        // Without a listener the first chunks would have nowhere to go, and
        // dropping them is exactly the silent loss this pipe exists to avoid.
        if (!endpoint.isListening(subscription)) return reply.success(status("eventStreamNotListening"))
        refusal(device)?.let { return reply.success(status(it)) }
        val generation = slot.acquire()
            ?: return reply.success(
                status(if (active?.owner?.isClosed == false || opening != null) "alreadyOpen" else "releaseInProgress"),
            )
        val attempt = Opening(endpoint, identity.deviceName, subscription)
        opening = attempt
        io.execute {
            val result = try {
                host.open(device, match)
            } catch (_: RuntimeException) {
                HostOpen.Failed("openFailed")
            }
            main.execute { finishOpen(attempt, device, generation, match, result, reply) }
        }
    }

    private fun finishOpen(
        attempt: Opening,
        device: HostDevice,
        generation: Long,
        match: MatchResult.Match,
        result: HostOpen,
        reply: ChannelReply,
    ) {
        opening = null
        if (result !is HostOpen.Opened) {
            val failure = result as HostOpen.Failed
            if (failure.reason in setOf("deviceChanged", "deviceNotFound", "openFailed", "permissionRevoked")) {
                gate.discardGrant(device.deviceName)
            }
            if (failure.released) slot.release(generation)
            return reply.success(attempt.cancelled?.let { status(it) } ?: status(failure.reason, failure.detail))
        }
        // The world may have moved while the open ran off the main thread.
        val refusal = attempt.cancelled ?: refusal(device)
        if (refusal != null) {
            release.execute {
                try {
                    result.port.stop()
                    result.port.close()
                    slot.release(generation)
                } catch (_: RuntimeException) {
                    // No proof of release. Keep the slot reserved.
                }
            }
            return reply.success(status(refusal))
        }
        val owner = OpenPortIoOwner(
            generation = generation,
            port = result.port,
            clock = clock,
            deliver = main,
            release = release,
            sink = object : OwnerSink {
                override fun onChunk(generation: Long, bytes: ByteArray) {
                    attempt.endpoint.emit(
                        attempt.subscription,
                        mapOf("event" to "bytes", "generation" to generation, "data" to bytes),
                    )
                }

                override fun onClosed(generation: Long, cause: ClosureCause, detail: String?) {
                    attempt.endpoint.emit(
                        attempt.subscription,
                        mapOf(
                            "event" to "closed",
                            "generation" to generation,
                            "cause" to cause.code,
                            "detail" to detail,
                        ),
                    )
                }
            },
            accessFailure = {
                probe(device)?.also { gate.discardGrant(device.deviceName) }
            },
            limits = limits,
            onReleased = { released ->
                slot.release(released)
                main.execute { if (active?.owner?.generation == released) active = null }
            },
        )
        active = Active(owner, attempt.endpoint, device.deviceName)
        // Another engine held the cable last: its reply history is in
        // another isolate, so the new owner drains first (r13 item 5).
        val handoff = lastOwner != null && lastOwner !== attempt.endpoint
        lastOwner = attempt.endpoint
        // Replied before the reader starts, so on the channel the reply
        // always precedes the first chunk of this generation.
        reply.success(
            mapOf("status" to "opened", "generation" to generation, "maxPacketSize" to match.maxPacket) +
                (if (handoff) mapOf("handoff" to true) else emptyMap()),
        )
        owner.start()
    }

    fun write(
        endpoint: OpenPortUsbEndpoint,
        generation: Long,
        data: ByteArray,
        timeoutMs: Long,
        epoch: Long,
        reply: ChannelReply,
    ) {
        val current = active
        val refusal = when {
            current == null || current.endpoint !== endpoint -> "not_open"
            current.owner.generation != generation -> "wrong_generation"
            timeoutMs !in 1L..limits.maxWriteTimeoutMs.toLong() -> "timeout_out_of_range"
            else -> null
        }
        if (refusal != null || current == null) {
            return reply.success(writeMap(WriteResult.notWritten(refusal ?: "not_open")))
        }
        current.owner.write(data, timeoutMs.toInt(), epoch) { reply.success(writeMap(it)) }
    }

    /** Confirmed once no write of an earlier epoch can begin a transfer or is still in one. */
    fun withdrawWrites(endpoint: OpenPortUsbEndpoint, generation: Long, epoch: Long, reply: ChannelReply) {
        val current = active
        if (current == null || current.endpoint !== endpoint || current.owner.generation != generation) {
            return reply.success(status("notOpen"))
        }
        current.owner.withdraw(epoch) { reply.success(status("withdrawn")) }
    }

    fun close(endpoint: OpenPortUsbEndpoint, generation: Long, reply: ChannelReply) {
        val current = active
        if (current == null || current.endpoint !== endpoint || current.owner.generation != generation) {
            return reply.success(status("notOpen"))
        }
        current.owner.close(ClosureCause.CLOSED_BY_OWNER, null) { confirmed ->
            reply.success(status(if (confirmed) "closed" else "releaseUnconfirmed"))
        }
    }

    /** The engine or its event stream went away; nothing may stay open for it. */
    fun endpointGone(endpoint: OpenPortUsbEndpoint, detail: String) {
        opening?.let { if (it.endpoint === endpoint) it.cancelled = it.cancelled ?: "openCancelled" }
        active?.let { if (it.endpoint === endpoint) it.owner.close(ClosureCause.CLOSED_BY_OWNER, detail) }
    }

    fun engineGone(endpoint: OpenPortUsbEndpoint, detail: String) {
        permissionOwner?.let { (owner, token) ->
            if (owner === endpoint) gate.cancel(token)?.deliver()
        }
        endpointGone(endpoint, detail)
    }

    private fun status(code: String, detail: String? = null): Map<String, Any?> =
        if (detail == null) mapOf("status" to code) else mapOf("status" to code, "detail" to detail)

    private fun writeMap(result: WriteResult): Map<String, Any?> = mapOf(
        "disposition" to result.disposition.code,
        "bytesAccepted" to result.bytesAccepted,
        "reason" to result.reason,
    )

    private companion object {
        const val USB_HOST_UNAVAILABLE = "usbHostUnavailable"
        const val VERDICT_OPENPORT = "openPort"
        const val MAX_CANDIDATES = 16
    }
}

/**
 * One Flutter engine's side of the two channels. It validates arguments and
 * forwards; all state that matters lives in [OpenPortUsbProcess].
 *
 * The surface is exactly list, request permission, open, write, withdraw
 * queued writes, close. There
 * is no control transfer, no configuration call and no way to name an
 * endpoint from Dart.
 */
internal class OpenPortUsbEndpoint(private val process: OpenPortUsbProcess) {
    private var sink: ((Map<String, Any?>) -> Unit)? = null

    private var subscription: String? = null

    fun isListening(token: String): Boolean = subscription == token

    fun onListen(token: String, events: (Map<String, Any?>) -> Unit) {
        subscription?.let { if (it != token) onCancel(it) }
        subscription = token
        sink = events
    }

    fun onCancel(token: String) {
        if (subscription != token) return
        subscription = null
        sink = null
        process.endpointGone(this, "event_stream_cancelled")
    }

    fun onEngineGone(detail: String) {
        subscription = null
        sink = null
        process.engineGone(this, detail)
    }

    fun emit(token: String, event: Map<String, Any?>) {
        if (subscription == token) sink?.invoke(event)
    }

    fun onMethod(method: String, arguments: Any?, reply: ChannelReply) {
        val once = OnceReply(reply)
        try {
            when (method) {
                "listCandidates" -> {
                    ChannelArguments(arguments, emptySet())
                    process.listCandidates(once)
                }
                "requestPermission" -> process.requestPermission(
                    this,
                    ChannelArguments(arguments, ChannelArguments.IDENTITY_KEYS).identity(),
                    once,
                )
                "open" -> {
                    val args = ChannelArguments(arguments, ChannelArguments.IDENTITY_KEYS + "subscription")
                    process.open(this, args.identity(), args.string("subscription", 64), once)
                }
                "write" -> {
                    val args = ChannelArguments(arguments, setOf("generation", "data", "timeoutMs", "epoch"))
                    process.write(
                        this,
                        args.long("generation", 1L..Long.MAX_VALUE),
                        args.bytes("data"),
                        args.long("timeoutMs", Int.MIN_VALUE.toLong()..Int.MAX_VALUE.toLong()),
                        args.long("epoch", 0L..Long.MAX_VALUE),
                        once,
                    )
                }
                "withdrawWrites" -> {
                    val args = ChannelArguments(arguments, setOf("generation", "epoch"))
                    process.withdrawWrites(
                        this,
                        args.long("generation", 1L..Long.MAX_VALUE),
                        args.long("epoch", 0L..Long.MAX_VALUE),
                        once,
                    )
                }
                "close" -> process.close(
                    this,
                    ChannelArguments(arguments, setOf("generation")).long("generation", 1L..Long.MAX_VALUE),
                    once,
                )
                else -> once.notImplemented()
            }
        } catch (bad: BadArguments) {
            once.error("bad_arguments", bad.detail)
        } catch (failure: RuntimeException) {
            // A malformed call or a platform surprise is answered, never
            // thrown into the engine's message loop.
            once.error("internal_error", failure.javaClass.simpleName)
        }
    }

    /** The platform throws on a second reply; an error path must not add one. */
    private class OnceReply(private val inner: ChannelReply) : ChannelReply {
        private var replied = false

        private fun first(): Boolean {
            if (replied) return false
            replied = true
            return true
        }

        override fun success(result: Map<String, Any?>) {
            if (first()) inner.success(result)
        }

        override fun error(code: String, message: String) {
            if (first()) inner.error(code, message)
        }

        override fun notImplemented() {
            if (first()) inner.notImplemented()
        }
    }
}
