package com.cbstudio.telltale.usb

/** What Dart named when it chose a device. All three must still be true at open. */
internal data class DeviceIdentity(
    val deviceName: String,
    val vendorId: Int,
    val productId: Int,
)

/** Terminal answer of one permission request. [code] is the stable wire value. */
internal enum class PermissionOutcome(val code: String) {
    GRANTED("granted"),
    DENIED("permissionDenied"),
    DETACHED("detached"),
    TIMED_OUT("permissionTimedOut"),
    CANCELLED("openCancelled"),
    FAILED("permissionRequestFailed"),
}

internal enum class OpenAuthorization(val code: String) {
    AUTHORIZED("authorized"),
    CHANGED("deviceChanged"),

    /** No grant from this process for this attachment of the device. */
    NOT_GRANTED("permissionNotGranted"),

    /** A grant exists but the operating system no longer honours it. */
    REVOKED("permissionRevoked"),
}

/**
 * The permission state machine, free of `android.*` so the JVM can test it.
 *
 * A request is bound to the device identity, a per-request random token and
 * the attach generation of that device name at request time. A result is
 * honoured only when it carries the pending token; a forged, late or
 * duplicate result finds no pending request with that token and does
 * nothing. Detaching or attaching the named device moves its generation, so
 * a grant earned by one physical attachment is never applied to the next
 * one, even if the operating system reuses the device name.
 *
 * The broadcast is treated as "the dialog finished" and nothing more: whether
 * permission exists is always asked of the operating system through the
 * probe, both when the result arrives and again at open.
 */
internal class UsbPermissionGate(private val maxTrackedDevices: Int = 32) {
    class Resolution(val outcome: PermissionOutcome, val complete: (PermissionOutcome) -> Unit) {
        fun deliver() = complete(outcome)
    }

    sealed interface Begin {
        data class Started(val attachGeneration: Long) : Begin
        data object Busy : Begin
    }

    private class Pending(
        val identity: HostDevice,
        val token: String,
        val attachGeneration: Long,
        val complete: (PermissionOutcome) -> Unit,
    )

    private class Grant(val identity: HostDevice, val attachGeneration: Long)

    private var pending: Pending? = null
    private var grant: Grant? = null
    private var attachCounter = 0L

    // A name that fell out of the bounded map answers with the highest
    // generation ever evicted, which no surviving grant can equal.
    private var evictedFloor = 0L
    private val attachGenerations = LinkedHashMap<String, Long>()

    @Synchronized
    fun attachGenerationOf(deviceName: String): Long = attachGenerations[deviceName] ?: evictedFloor

    /** One request at a time: a second dialog over the first has no defined owner. */
    @Synchronized
    fun begin(
        identity: HostDevice,
        token: String,
        complete: (PermissionOutcome) -> Unit,
    ): Begin {
        if (pending != null) return Begin.Busy
        val generation = attachGenerationOf(identity.deviceName)
        grant = null
        pending = Pending(identity, token, generation, complete)
        return Begin.Started(generation)
    }

    /** Forgets a request whose system call could not be made. */
    @Synchronized
    fun abandon(token: String) {
        if (pending?.token == token) pending = null
    }

    @Synchronized
    fun onResult(token: String?, probe: (HostDevice) -> PermissionOutcome): Resolution? {
        val current = pending ?: return null
        if (token == null || token != current.token) return null
        pending = null
        if (attachGenerationOf(current.identity.deviceName) != current.attachGeneration) {
            return Resolution(PermissionOutcome.DETACHED, current.complete)
        }
        val outcome = probe(current.identity)
        if (outcome == PermissionOutcome.GRANTED) grant = Grant(current.identity, current.attachGeneration)
        return Resolution(outcome, current.complete)
    }

    @Synchronized
    fun onTimeout(token: String): Resolution? = endPending(token, PermissionOutcome.TIMED_OUT)

    @Synchronized
    fun cancel(token: String): Resolution? = endPending(token, PermissionOutcome.CANCELLED)

    private fun endPending(token: String, outcome: PermissionOutcome): Resolution? {
        val current = pending ?: return null
        if (token != current.token) return null
        pending = null
        return Resolution(outcome, current.complete)
    }

    /** Attach and detach both end the previous attachment of [deviceName]. */
    @Synchronized
    fun onAttachmentChanged(deviceName: String): Resolution? {
        attachCounter += 1
        attachGenerations.remove(deviceName)
        attachGenerations[deviceName] = attachCounter
        while (attachGenerations.size > maxTrackedDevices) {
            val eldest = attachGenerations.entries.iterator().next()
            if (eldest.value > evictedFloor) evictedFloor = eldest.value
            attachGenerations.remove(eldest.key)
        }
        val current = pending ?: return null
        if (current.identity.deviceName != deviceName) return null
        pending = null
        return Resolution(PermissionOutcome.DETACHED, current.complete)
    }

    /**
     * A change was reported without a device name. Which attachment ended is
     * unknown, so every grant and the pending request end with it.
     */
    @Synchronized
    fun onAllAttachmentsChanged(): Resolution? {
        attachCounter += 1
        evictedFloor = attachCounter
        attachGenerations.clear()
        grant = null
        val current = pending ?: return null
        pending = null
        return Resolution(PermissionOutcome.DETACHED, current.complete)
    }

    @Synchronized
    fun discardGrant(name: String) {
        if (grant?.identity?.deviceName == name) grant = null
    }

    @Synchronized
    fun authorizeOpen(identity: HostDevice, hasPermissionNow: Boolean): OpenAuthorization {
        val held = grant ?: return OpenAuthorization.NOT_GRANTED
        if (held.identity.deviceName != identity.deviceName) return OpenAuthorization.NOT_GRANTED
        if (held.identity != identity) {
            grant = null
            return OpenAuthorization.CHANGED
        }
        if (held.attachGeneration != attachGenerationOf(identity.deviceName)) {
            grant = null
            return OpenAuthorization.NOT_GRANTED
        }
        if (!hasPermissionNow) {
            grant = null
            return OpenAuthorization.REVOKED
        }
        return OpenAuthorization.AUTHORIZED
    }
}

/**
 * Runs a release action exactly once however many paths reach it. A receiver
 * unregistered twice throws, and one never unregistered leaks.
 */
internal class ReleaseOnce(private val action: () -> Unit) {
    private var released = false

    fun release() {
        synchronized(this) {
            if (released) return
            released = true
        }
        action()
    }
}
