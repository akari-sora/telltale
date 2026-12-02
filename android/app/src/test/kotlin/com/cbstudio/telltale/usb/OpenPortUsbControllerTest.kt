package com.cbstudio.telltale.usb

import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

private class FakeReply : ChannelReply {
    val answers = ArrayList<Any>()

    override fun success(result: Map<String, Any?>) {
        answers.add(result)
    }

    override fun error(code: String, message: String) {
        answers.add("error:$code:$message")
    }

    override fun notImplemented() {
        answers.add("notImplemented")
    }

    val map: Map<*, *> get() = answers.single() as Map<*, *>
    val status: Any? get() = map["status"]
}

private class FakeHost : UsbHost {
    var available = true
    val attached = LinkedHashMap<String, UsbDescriptorSnapshot>()
    val permitted = HashSet<String>()
    var failRequest = false
    var deliverResult: ((String?) -> Unit)? = null
    var lastToken: String? = null
    var receiverReleases = 0
    var watcher: ((String?) -> Unit)? = null
    var watchCalls = 0
    var classify = ClosureCause.IO_FAILURE
    val ports = ArrayList<FakePort>()
    var openFailure: String? = null
    val openedWith = ArrayList<MatchResult.Match>()

    override fun isAvailable() = available

    override fun devices() = attached.map { HostDevice(it.key, it.value) }

    override fun hasPermission(deviceName: String) = deviceName in permitted

    override fun requestPermission(deviceName: String, token: String, onResult: (String?) -> Unit): ReleaseOnce? {
        if (failRequest) return null
        lastToken = token
        deliverResult = onResult
        return ReleaseOnce { receiverReleases += 1 }
    }

    override fun open(deviceName: String, match: MatchResult.Match): HostOpen {
        openedWith.add(match)
        openFailure?.let { return HostOpen.Failed(it) }
        return HostOpen.Opened(FakePort().also(ports::add))
    }

    override fun classifyFailure(deviceName: String) = classify

    override fun watchAttachment(onChanged: (String?) -> Unit) {
        watchCalls += 1
        watcher = onChanged
    }
}

class OpenPortUsbControllerTest {
    private val host = FakeHost()
    private val main = QueueExecutor()
    private val io = ManualExecutor()
    private val releaser = QueueExecutor()
    private val scheduled = ArrayList<Pair<Long, () -> Unit>>()
    private var cancelledTimeouts = 0
    private var tokens = 0
    private val process = OpenPortUsbProcess(
        host = host,
        clock = FakeClock(),
        main = main,
        io = io,
        release = releaser,
        scheduler = { delayMs, task ->
            scheduled.add(delayMs to task)
            val cancel: () -> Unit = { cancelledTimeouts += 1 }
            cancel
        },
        newToken = { "token-${++tokens}" },
    )
    private val endpoint = OpenPortUsbEndpoint(process)
    private val events = ArrayList<Map<String, Any?>>()
    private val identityArgs = mapOf("deviceName" to DEVICE_A, "vendorId" to VID, "productId" to PID)

    init {
        host.attached[DEVICE_A] = openPort()
        endpoint.onListen { events.add(it) }
    }

    @After
    fun tearDown() {
        endpoint.onEngineGone("teardown")
        settle()
    }

    private fun call(method: String, arguments: Any? = null, on: OpenPortUsbEndpoint = endpoint): FakeReply {
        val reply = FakeReply()
        on.onMethod(method, arguments, reply)
        return reply
    }

    /** Runs what a test-thread close queued: the release, then its replies. */
    private fun settle() {
        main.runAll()
        releaser.runAll()
        main.runAll()
    }

    private fun grant() {
        val reply = call("requestPermission", identityArgs)
        host.permitted.add(DEVICE_A)
        host.deliverResult!!(host.lastToken)
        assertEquals("granted", reply.status)
    }

    private fun open(on: OpenPortUsbEndpoint = endpoint): FakeReply {
        val reply = call("open", identityArgs, on)
        io.runAll()
        main.runAll()
        return reply
    }

    private fun describe(event: Map<String, Any?>) = event.mapValues { (_, value) ->
        if (value is ByteArray) value.toList() else value
    }

    // ---- listCandidates -------------------------------------------------

    @Test
    fun `no usb host is a typed answer, not an error`() {
        host.available = false
        assertEquals(mapOf("status" to "usbHostUnavailable"), call("listCandidates").map)
        assertEquals("usbHostUnavailable", call("requestPermission", identityArgs).status)
        assertEquals("usbHostUnavailable", call("open", identityArgs).status)
        assertEquals(0, host.watchCalls)
    }

    @Test
    fun `each attached device is judged on its own and strangers are not listed`() {
        host.attached.clear()
        host.attached["usb-test-ftdi-cable"] = openPort(productId = 0x6001)
        host.attached["usb-test-bootloader"] = openPort(productId = 0xCC4B)
        host.attached[DEVICE_A] = openPort()
        host.attached["usb-test-storage"] = openPort(productId = 0xCC4C)
        host.attached["usb-test-broken"] = openPort(interfaces = listOf(dataInterface(BULK_IN)))
        assertEquals(
            mapOf(
                "status" to "ok",
                "candidates" to listOf(
                    mapOf("deviceName" to "usb-test-bootloader", "vendorId" to 0x0403, "productId" to 0xCC4B, "verdict" to "bootloaderMode"),
                    mapOf("deviceName" to DEVICE_A, "vendorId" to 0x0403, "productId" to 0xCC4D, "verdict" to "openPort"),
                    mapOf("deviceName" to "usb-test-storage", "vendorId" to 0x0403, "productId" to 0xCC4C, "verdict" to "storageModeRemoveSdCard"),
                    mapOf("deviceName" to "usb-test-broken", "vendorId" to 0x0403, "productId" to 0xCC4D, "verdict" to "endpointsUnexpected"),
                ),
            ),
            call("listCandidates").map,
        )
    }

    @Test
    fun `the candidate list is bounded`() {
        host.attached.clear()
        repeat(20) { host.attached["usb-test-$it"] = openPort() }
        assertEquals(16, (call("listCandidates").map["candidates"] as List<*>).size)
    }

    @Test
    fun `the attachment watcher is installed once`() {
        call("listCandidates")
        call("listCandidates")
        call("requestPermission", identityArgs)
        assertEquals(1, host.watchCalls)
    }

    // ---- argument validation --------------------------------------------

    @Test
    fun `malformed calls are answered with an error and never thrown`() {
        val bad = listOf(
            "listCandidates" to "not a map",
            "listCandidates" to mapOf("extra" to 1),
            "requestPermission" to null,
            "requestPermission" to (identityArgs - "vendorId"),
            "requestPermission" to (identityArgs + ("serial" to "x")),
            "requestPermission" to (identityArgs + ("deviceName" to 7)),
            "requestPermission" to (identityArgs + ("deviceName" to "")),
            "requestPermission" to (identityArgs + ("deviceName" to "x".repeat(256))),
            "requestPermission" to (identityArgs + ("vendorId" to "1027")),
            "requestPermission" to (identityArgs + ("vendorId" to 0x10000)),
            "requestPermission" to (identityArgs + ("productId" to -1)),
            "requestPermission" to (identityArgs + ("productId" to 1.5)),
            "open" to listOf(DEVICE_A),
            "open" to mapOf(1 to 2),
            "write" to mapOf("generation" to 1, "data" to listOf(1, 2), "timeoutMs" to 100),
            "write" to mapOf("generation" to 0, "data" to ByteArray(1), "timeoutMs" to 100),
            "write" to mapOf("generation" to 1, "data" to ByteArray(1), "timeoutMs" to "100"),
            "write" to mapOf("generation" to 1, "data" to ByteArray(1), "timeoutMs" to Long.MAX_VALUE),
            "write" to mapOf("generation" to 1, "data" to ByteArray(1)),
            "close" to mapOf("generation" to "1"),
            "close" to emptyMap<String, Any>(),
        )
        for ((method, arguments) in bad) {
            val answer = call(method, arguments).answers.single()
            assertTrue("$method $arguments -> $answer", answer is String && answer.startsWith("error:bad_arguments:"))
        }
        assertNull(host.deliverResult)
        assertTrue(host.openedWith.isEmpty())
    }

    @Test
    fun `an unknown method is not implemented`() {
        assertEquals(listOf<Any>("notImplemented"), call("controlTransfer", mapOf("request" to 0x22)).answers)
        assertEquals(listOf<Any>("notImplemented"), call("setConfiguration").answers)
    }

    @Test
    fun `a host that throws is answered as an internal error`() {
        val throwing = object : UsbHost by host {
            override fun isAvailable(): Boolean = throw IllegalStateException("binder died")
        }
        val local = OpenPortUsbEndpoint(
            OpenPortUsbProcess(throwing, FakeClock(), main, io, INLINE, { _, _ -> { } }, { "t" }),
        )
        val reply = FakeReply()
        local.onMethod("listCandidates", null, reply)
        assertEquals(listOf<Any>("error:internal_error:IllegalStateException"), reply.answers)
    }

    // ---- permission -----------------------------------------------------

    @Test
    fun `a granted request answers granted and releases its receiver and timeout once`() {
        val reply = call("requestPermission", identityArgs)
        assertTrue(reply.answers.isEmpty())
        assertEquals(120_000L, scheduled.single().first)
        host.permitted.add(DEVICE_A)
        host.deliverResult!!("token-1")
        host.deliverResult!!("token-1") // duplicate broadcast
        assertEquals(mapOf("status" to "granted"), reply.map)
        assertEquals(1, host.receiverReleases)
        assertEquals(1, cancelledTimeouts)
    }

    @Test
    fun `the broadcast alone does not grant, the system's answer does`() {
        val reply = call("requestPermission", identityArgs)
        host.deliverResult!!("token-1") // hasPermission is still false
        assertEquals("permissionDenied", reply.status)
        assertEquals("permissionNotGranted", open().status)
    }

    @Test
    fun `a forged token answers nothing and opens nothing`() {
        val reply = call("requestPermission", identityArgs)
        host.permitted.add(DEVICE_A)
        host.deliverResult!!("token-0")
        host.deliverResult!!(null)
        assertTrue(reply.answers.isEmpty())
        assertEquals("permissionNotGranted", open().status)
        assertTrue(host.openedWith.isEmpty())
    }

    @Test
    fun `detach and re-attach between request and result opens nothing`() {
        call("listCandidates")
        val reply = call("requestPermission", identityArgs)
        host.watcher!!(DEVICE_A)
        assertEquals("detached", reply.status)
        host.watcher!!(DEVICE_A)
        host.permitted.add(DEVICE_A)
        host.deliverResult!!("token-1") // the late answer of the old dialog
        assertEquals(1, reply.answers.size)
        assertEquals("permissionNotGranted", open().status)
        assertTrue(host.openedWith.isEmpty())
    }

    @Test
    fun `a second request while one is pending is refused`() {
        call("requestPermission", identityArgs)
        assertEquals("permissionRequestPending", call("requestPermission", identityArgs).status)
    }

    @Test
    fun `an unanswered dialog times out and frees the gate`() {
        val reply = call("requestPermission", identityArgs)
        scheduled.single().second()
        assertEquals("permissionTimedOut", reply.status)
        assertEquals(1, host.receiverReleases)
        assertTrue(call("requestPermission", identityArgs).answers.isEmpty())
    }

    @Test
    fun `a request the system refuses to start is reported and does not block the next`() {
        host.failRequest = true
        assertEquals("permissionRequestFailed", call("requestPermission", identityArgs).status)
        host.failRequest = false
        assertTrue(call("requestPermission", identityArgs).answers.isEmpty())
    }

    @Test
    fun `permission is only requested for a claimable device`() {
        host.attached["usb-test-bootloader"] = openPort(productId = 0xCC4B)
        assertEquals(
            "bootloaderMode",
            call("requestPermission", mapOf("deviceName" to "usb-test-bootloader", "vendorId" to VID, "productId" to 0xCC4B)).status,
        )
        assertEquals("deviceNotFound", call("requestPermission", identityArgs + ("deviceName" to DEVICE_B)).status)
        assertEquals("identityMismatch", call("requestPermission", identityArgs + ("productId" to 0xCC4B)).status)
        assertNull(host.deliverResult)
    }

    // ---- open -----------------------------------------------------------

    @Test
    fun `open succeeds only after a grant and reports generation and packet size`() {
        assertEquals("permissionNotGranted", open().status)
        grant()
        assertEquals(mapOf("status" to "opened", "generation" to 1L, "maxPacketSize" to 64), open().map)
        assertEquals(listOf(MatchResult.Match(1, 0x82, 0x02, 64)), host.openedWith)
    }

    @Test
    fun `permission lost between grant and open is revoked`() {
        grant()
        host.permitted.clear()
        assertEquals("permissionRevoked", open().status)
        assertTrue(host.openedWith.isEmpty())
    }

    @Test
    fun `open without an event listener is refused`() {
        grant()
        endpoint.onCancel()
        assertEquals("eventStreamNotListening", open().status)
        assertTrue(host.openedWith.isEmpty())
    }

    @Test
    fun `a second open is refused from the same engine and from another`() {
        grant()
        assertEquals("opened", open().status)
        assertEquals("alreadyOpen", open().status)
        val other = OpenPortUsbEndpoint(process)
        other.onListen { }
        assertEquals("alreadyOpen", open(other).status)
        assertEquals(1, host.ports.size)
    }

    @Test
    fun `an open already in progress refuses a second one`() {
        grant()
        val first = call("open", identityArgs)
        assertEquals("alreadyOpen", call("open", identityArgs).status)
        io.runAll()
        main.runAll()
        assertEquals("opened", first.status)
        assertEquals(1, host.ports.size)
    }

    @Test
    fun `generations increase across opens and a failed open burns one`() {
        grant()
        assertEquals(1L, open().map["generation"])
        assertEquals("closed", call("close", mapOf("generation" to 1)).also { settle() }.status)
        host.openFailure = "claimFailed"
        assertEquals("claimFailed", open().status)
        host.openFailure = null
        assertEquals(3L, open().map["generation"])
    }

    @Test
    fun `detach while the open is in progress closes the port and reports detached`() {
        call("listCandidates")
        grant()
        val reply = call("open", identityArgs)
        host.watcher!!(DEVICE_A)
        io.runAll()
        settle()
        assertEquals("detached", reply.status)
        assertEquals(1, host.ports.single().closeCalls.get())
        assertNull(process.slot.current())
    }

    @Test
    fun `the engine going away during open closes the port`() {
        grant()
        val reply = call("open", identityArgs)
        endpoint.onEngineGone("engine_destroyed")
        io.runAll()
        settle()
        assertEquals("openCancelled", reply.status)
        assertEquals(1, host.ports.single().closeCalls.get())
    }

    // ---- write, events, close ------------------------------------------

    @Test
    fun `write maps the owner's result and refuses foreign generations`() {
        grant()
        open()
        val wrong = call("write", mapOf("generation" to 2, "data" to byteArrayOf(1), "timeoutMs" to 100))
        assertEquals(
            mapOf("disposition" to "provenNotWritten", "bytesAccepted" to 0, "reason" to "wrong_generation"),
            wrong.map,
        )
        val other = OpenPortUsbEndpoint(process)
        val foreign = call("write", mapOf("generation" to 1, "data" to byteArrayOf(1), "timeoutMs" to 100), other)
        assertEquals("not_open", foreign.map["reason"])
        val range = call("write", mapOf("generation" to 1, "data" to byteArrayOf(1), "timeoutMs" to 0))
        assertEquals("timeout_out_of_range", range.map["reason"])
        assertTrue(host.ports.single().writeCalls.isEmpty())

        val ok = call("write", mapOf("generation" to 1L, "data" to byteArrayOf(7, 8, 9), "timeoutMs" to 100))
        main.runUntil { ok.answers.isNotEmpty() }
        assertEquals(mapOf("disposition" to "written", "bytesAccepted" to 3, "reason" to null), ok.map)
        assertEquals(listOf(WriteCall(7, 0, 3, 100)), host.ports.single().writeCalls)
    }

    @Test
    fun `received bytes and the closure carry the generation`() {
        grant()
        open()
        val port = host.ports.single()
        port.reads.add(ReadOutcome.Data(byteArrayOf(0x61, 0x72)))
        main.runUntil { events.isNotEmpty() }
        assertEquals(
            mapOf("event" to "bytes", "generation" to 1L, "data" to listOf<Byte>(0x61, 0x72)),
            describe(events.single()),
        )
        host.classify = ClosureCause.PERMISSION_REVOKED
        port.reads.add(ReadOutcome.Failed("rx_wait_failed"))
        main.runUntil { events.size == 2 }
        assertEquals(
            mapOf("event" to "closed", "generation" to 1L, "cause" to "permissionRevoked", "detail" to "rx_wait_failed"),
            events[1],
        )
        // Until the release has run the slot stays held: the cable is not free yet.
        assertEquals("releaseInProgress", open().status)
        releaser.runUntil { process.slot.current() == null }
        assertEquals(1, port.closeCalls.get())
        assertNull(process.slot.current())
    }

    @Test
    fun `the detach broadcast for the owned device closes it as detached`() {
        call("listCandidates")
        grant()
        open()
        host.watcher!!(DEVICE_B)
        main.runAll()
        assertTrue(events.isEmpty())
        host.watcher!!(DEVICE_A)
        settle()
        assertEquals(
            listOf(mapOf("event" to "closed", "generation" to 1L, "cause" to "detached", "detail" to null)),
            events,
        )
        assertEquals(1, host.ports.single().closeCalls.get())
        // The grant died with the attachment.
        assertEquals("permissionNotGranted", open().status)
    }

    @Test
    fun `close answers once released, is refused for strangers, and is idempotent`() {
        grant()
        open()
        val other = OpenPortUsbEndpoint(process)
        assertEquals("notOpen", call("close", mapOf("generation" to 1), other).status)
        assertEquals("notOpen", call("close", mapOf("generation" to 2)).status)
        val reply = call("close", mapOf("generation" to 1))
        main.runAll()
        assertTrue("answered before the cable was released", reply.answers.isEmpty())
        settle()
        assertEquals("closed", reply.status)
        assertEquals("closedByOwner", events.single()["cause"])
        assertEquals("notOpen", call("close", mapOf("generation" to 1)).status)
        assertEquals(1, host.ports.single().closeCalls.get())
        val late = call("write", mapOf("generation" to 1, "data" to byteArrayOf(1), "timeoutMs" to 100))
        assertEquals("not_open", late.map["reason"])
    }

    @Test
    fun `cancelling the event stream or losing the engine closes the pipe`() {
        grant()
        open()
        endpoint.onCancel()
        settle()
        assertEquals(1, host.ports[0].closeCalls.get())
        assertNull(process.slot.current())

        endpoint.onListen { events.add(it) }
        open()
        endpoint.onEngineGone("engine_destroyed")
        settle()
        assertEquals(1, host.ports[1].closeCalls.get())
        // No listener remained, so nothing was emitted for either closure.
        assertTrue(events.isEmpty())
    }
}
