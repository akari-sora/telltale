package com.cbstudio.telltale.usb

import java.util.concurrent.Executor

/** One attached device as the host sees it: its transient name and descriptors. */
internal data class HostDevice(val deviceName: String, val snapshot: UsbDescriptorSnapshot)

internal sealed interface HostOpen {
    class Opened(val port: BulkPort) : HostOpen

    /** [reason] is a stable wire code such as `openFailed` or `claimFailed`. */
    class Failed(val reason: String) : HostOpen
}

/**
 * Everything the channel logic needs from Android, and nothing else. The
 * production implementation is `AndroidUsbHost`; tests use a fake.
 */
internal interface UsbHost {
    fun isAvailable(): Boolean

    fun devices(): List<HostDevice>

    fun hasPermission(deviceName: String): Boolean

    /**
     * Shows the system dialog. [onResult] receives the token carried by the
     * result broadcast, on the main thread. Returns the handle that removes
     * the result receiver, or null when the request could not be started.
     */
    fun requestPermission(deviceName: String, token: String, onResult: (String?) -> Unit): ReleaseOnce?

    /** Blocking; never called on the main thread. */
    fun open(deviceName: String, match: MatchResult.Match): HostOpen

    fun classifyFailure(deviceName: String): ClosureCause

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

    private class Opening(val endpoint: OpenPortUsbEndpoint, val deviceName: String) {
        var cancelled: String? = null
    }

    val gate = UsbPermissionGate()
    val slot = OpenPortOwnerSlot()
    private var active: Active? = null
    private var opening: Opening? = null
    private var watching = false

    private fun ensureWatching() {
        if (watching) return
        watching = true
        host.watchAttachment(::onAttachmentChanged)
    }

    private fun onAttachmentChanged(deviceName: String?) {
        if (deviceName == null) {
            gate.onAllAttachmentsChanged()?.deliver()
        } else {
            gate.onAttachmentChanged(deviceName)?.deliver()
        }
        opening?.let { if (deviceName == null || it.deviceName == deviceName) it.cancelled = "detached" }
        active?.let {
            if (deviceName == null || it.deviceName == deviceName) {
                it.owner.close(ClosureCause.DETACHED, null)
            }
        }
    }

    fun listCandidates(reply: ChannelReply) {
        if (!host.isAvailable()) return reply.success(status(USB_HOST_UNAVAILABLE))
        ensureWatching()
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
    private fun resolve(identity: DeviceIdentity, reply: ChannelReply): MatchResult.Match? {
        if (!host.isAvailable()) {
            reply.success(status(USB_HOST_UNAVAILABLE))
            return null
        }
        ensureWatching()
        // Looked up by the exact name the user chose. "The first OpenPort"
        // is never a substitute when that one is gone.
        val device = host.devices().firstOrNull { it.deviceName == identity.deviceName }
        if (device == null) {
            reply.success(status("deviceNotFound"))
            return null
        }
        if (device.snapshot.vendorId != identity.vendorId || device.snapshot.productId != identity.productId) {
            reply.success(status("identityMismatch"))
            return null
        }
        return when (val verdict = OpenPortDeviceMatcher.match(device.snapshot)) {
            is MatchResult.Match -> verdict
            is MatchResult.Refused -> {
                reply.success(status(verdict.reason.code))
                null
            }
        }
    }

    fun requestPermission(identity: DeviceIdentity, reply: ChannelReply) {
        resolve(identity, reply) ?: return
        val token = newToken()
        var receiver: ReleaseOnce? = null
        var cancelTimeout: () -> Unit = {}
        var resolved = false
        val begin = gate.begin(identity, token) { outcome ->
            resolved = true
            receiver?.release()
            cancelTimeout()
            reply.success(status(outcome.code))
        }
        if (begin is UsbPermissionGate.Begin.Busy) {
            return reply.success(status("permissionRequestPending"))
        }
        cancelTimeout = scheduler.schedule(permissionTimeoutMs) { gate.onTimeout(token)?.deliver() }
        receiver = host.requestPermission(identity.deviceName, token) { carried ->
            gate.onResult(carried, host::hasPermission)?.deliver()
        }
        // A result that arrived before the handle existed could not release it.
        if (resolved) receiver?.release()
        if (receiver == null && !resolved) {
            gate.abandon(token)
            cancelTimeout()
            reply.success(status("permissionRequestFailed"))
        }
    }

    fun open(endpoint: OpenPortUsbEndpoint, identity: DeviceIdentity, reply: ChannelReply) {
        val match = resolve(identity, reply) ?: return
        // Without a listener the first chunks would have nowhere to go, and
        // dropping them is exactly the silent loss this pipe exists to avoid.
        if (!endpoint.isListening) return reply.success(status("eventStreamNotListening"))
        val authorization = gate.authorizeOpen(identity, host.hasPermission(identity.deviceName))
        if (authorization != OpenAuthorization.AUTHORIZED) return reply.success(status(authorization.code))
        val generation = slot.acquire()
            ?: return reply.success(
                status(if (active != null || opening != null) "alreadyOpen" else "releaseInProgress"),
            )
        val attempt = Opening(endpoint, identity.deviceName)
        opening = attempt
        io.execute {
            val result = try {
                host.open(identity.deviceName, match)
            } catch (_: RuntimeException) {
                HostOpen.Failed("openFailed")
            }
            main.execute { finishOpen(attempt, identity, generation, match, result, reply) }
        }
    }

    private fun finishOpen(
        attempt: Opening,
        identity: DeviceIdentity,
        generation: Long,
        match: MatchResult.Match,
        result: HostOpen,
        reply: ChannelReply,
    ) {
        opening = null
        if (result !is HostOpen.Opened) {
            slot.release(generation)
            return reply.success(status((result as HostOpen.Failed).reason))
        }
        // The world may have moved while the open ran off the main thread.
        val refusal = attempt.cancelled ?: gate
            .authorizeOpen(identity, host.hasPermission(identity.deviceName))
            .takeIf { it != OpenAuthorization.AUTHORIZED }?.code
        if (refusal != null) {
            release.execute {
                try {
                    result.port.close()
                } catch (_: RuntimeException) {
                    // Already unusable; the slot below is what matters.
                }
                slot.release(generation)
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
                        mapOf("event" to "bytes", "generation" to generation, "data" to bytes),
                    )
                }

                override fun onClosed(generation: Long, cause: ClosureCause, detail: String?) {
                    if (active?.owner?.generation == generation) active = null
                    attempt.endpoint.emit(
                        mapOf(
                            "event" to "closed",
                            "generation" to generation,
                            "cause" to cause.code,
                            "detail" to detail,
                        ),
                    )
                }
            },
            classifyFailure = { host.classifyFailure(identity.deviceName) },
            limits = limits,
            onReleased = { slot.release(it) },
        )
        active = Active(owner, attempt.endpoint, identity.deviceName)
        // Replied before the reader starts, so on the channel the reply
        // always precedes the first chunk of this generation.
        reply.success(
            mapOf("status" to "opened", "generation" to generation, "maxPacketSize" to match.maxPacket),
        )
        owner.start()
    }

    fun write(
        endpoint: OpenPortUsbEndpoint,
        generation: Long,
        data: ByteArray,
        timeoutMs: Long,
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
        current.owner.write(data, timeoutMs.toInt()) { reply.success(writeMap(it)) }
    }

    fun close(endpoint: OpenPortUsbEndpoint, generation: Long, reply: ChannelReply) {
        val current = active
        if (current == null || current.endpoint !== endpoint || current.owner.generation != generation) {
            return reply.success(status("notOpen"))
        }
        current.owner.close(ClosureCause.CLOSED_BY_OWNER, null) { reply.success(status("closed")) }
    }

    /** The engine or its event stream went away; nothing may stay open for it. */
    fun endpointGone(endpoint: OpenPortUsbEndpoint, detail: String) {
        opening?.let { if (it.endpoint === endpoint) it.cancelled = "openCancelled" }
        active?.let { if (it.endpoint === endpoint) it.owner.close(ClosureCause.CLOSED_BY_OWNER, detail) }
    }

    private fun status(code: String): Map<String, Any?> = mapOf("status" to code)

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
 * The surface is exactly list, request permission, open, write, close. There
 * is no control transfer, no configuration call and no way to name an
 * endpoint from Dart.
 */
internal class OpenPortUsbEndpoint(private val process: OpenPortUsbProcess) {
    private var sink: ((Map<String, Any?>) -> Unit)? = null

    val isListening: Boolean get() = sink != null

    fun onListen(events: (Map<String, Any?>) -> Unit) {
        sink = events
    }

    fun onCancel() {
        sink = null
        process.endpointGone(this, "event_stream_cancelled")
    }

    fun onEngineGone(detail: String) {
        sink = null
        process.endpointGone(this, detail)
    }

    fun emit(event: Map<String, Any?>) {
        sink?.invoke(event)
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
                    ChannelArguments(arguments, ChannelArguments.IDENTITY_KEYS).identity(),
                    once,
                )
                "open" -> process.open(
                    this,
                    ChannelArguments(arguments, ChannelArguments.IDENTITY_KEYS).identity(),
                    once,
                )
                "write" -> {
                    val args = ChannelArguments(arguments, setOf("generation", "data", "timeoutMs"))
                    process.write(
                        this,
                        args.long("generation", 1L..Long.MAX_VALUE),
                        args.bytes("data"),
                        args.long("timeoutMs", Int.MIN_VALUE.toLong()..Int.MAX_VALUE.toLong()),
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
