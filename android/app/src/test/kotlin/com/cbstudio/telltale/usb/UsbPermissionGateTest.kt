package com.cbstudio.telltale.usb

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class UsbPermissionGateTest {
    private val identity = HostDevice(DEVICE_A, openPort(), 7, UsbDeviceNode(1, 11, 21))
    private val outcomes = ArrayList<PermissionOutcome>()
    private val gate = UsbPermissionGate()

    private fun begin(token: String = "token-1") = gate.begin(identity, token) { outcomes.add(it) }

    @Test
    fun `a grant with the pending token authorises open`() {
        assertTrue(begin() is UsbPermissionGate.Begin.Started)
        gate.onResult("token-1") { PermissionOutcome.GRANTED }!!.deliver()
        assertEquals(listOf(PermissionOutcome.GRANTED), outcomes)
        assertEquals(OpenAuthorization.AUTHORIZED, gate.authorizeOpen(identity, hasPermissionNow = true))
    }

    @Test
    fun `a denial resolves denied and authorises nothing`() {
        begin()
        gate.onResult("token-1") { PermissionOutcome.DENIED }!!.deliver()
        assertEquals(listOf(PermissionOutcome.DENIED), outcomes)
        // Even if the system later says yes, there is no grant from this gate.
        assertEquals(OpenAuthorization.NOT_GRANTED, gate.authorizeOpen(identity, hasPermissionNow = true))
    }

    @Test
    fun `a forged token is ignored and the real result still lands`() {
        begin()
        assertNull(gate.onResult("forged") { PermissionOutcome.GRANTED })
        assertNull(gate.onResult(null) { PermissionOutcome.GRANTED })
        assertEquals(OpenAuthorization.NOT_GRANTED, gate.authorizeOpen(identity, hasPermissionNow = true))
        gate.onResult("token-1") { PermissionOutcome.GRANTED }!!.deliver()
        assertEquals(listOf(PermissionOutcome.GRANTED), outcomes)
    }

    @Test
    fun `a duplicate result does nothing`() {
        begin()
        gate.onResult("token-1") { PermissionOutcome.GRANTED }!!.deliver()
        assertNull(gate.onResult("token-1") { PermissionOutcome.GRANTED })
        assertEquals(1, outcomes.size)
    }

    @Test
    fun `a result with no request pending does nothing`() {
        assertNull(gate.onResult("token-1") { PermissionOutcome.GRANTED })
        assertEquals(OpenAuthorization.NOT_GRANTED, gate.authorizeOpen(identity, hasPermissionNow = true))
    }

    @Test
    fun `detach while pending resolves detached and a late result opens nothing`() {
        begin()
        gate.onAttachmentChanged(DEVICE_A)!!.deliver() // detached
        assertNull(gate.onAttachmentChanged(DEVICE_A)) // re-attached under the same name
        assertEquals(listOf(PermissionOutcome.DETACHED), outcomes)
        assertNull(gate.onResult("token-1") { PermissionOutcome.GRANTED })
        assertEquals(OpenAuthorization.NOT_GRANTED, gate.authorizeOpen(identity, hasPermissionNow = true))
    }

    @Test
    fun `a grant does not survive detach and re-attach`() {
        begin()
        gate.onResult("token-1") { PermissionOutcome.GRANTED }!!.deliver()
        gate.onAttachmentChanged(DEVICE_A)
        gate.onAttachmentChanged(DEVICE_A)
        assertEquals(OpenAuthorization.NOT_GRANTED, gate.authorizeOpen(identity, hasPermissionNow = true))
    }

    @Test
    fun `another device changing does not disturb a pending request or a grant`() {
        begin()
        assertNull(gate.onAttachmentChanged(DEVICE_B))
        gate.onResult("token-1") { PermissionOutcome.GRANTED }!!.deliver()
        gate.onAttachmentChanged(DEVICE_B)
        assertEquals(OpenAuthorization.AUTHORIZED, gate.authorizeOpen(identity, hasPermissionNow = true))
    }

    @Test
    fun `an unnamed attachment change ends every grant and the pending request`() {
        begin()
        gate.onResult("token-1") { PermissionOutcome.GRANTED }!!.deliver()
        begin("token-2")
        gate.onAllAttachmentsChanged()!!.deliver()
        assertEquals(listOf(PermissionOutcome.GRANTED, PermissionOutcome.DETACHED), outcomes)
        assertEquals(OpenAuthorization.NOT_GRANTED, gate.authorizeOpen(identity, hasPermissionNow = true))
    }

    @Test
    fun `permission missing at open is revoked and consumes the grant`() {
        begin()
        gate.onResult("token-1") { PermissionOutcome.GRANTED }!!.deliver()
        assertEquals(OpenAuthorization.REVOKED, gate.authorizeOpen(identity, hasPermissionNow = false))
        assertEquals(OpenAuthorization.NOT_GRANTED, gate.authorizeOpen(identity, hasPermissionNow = true))
    }

    @Test
    fun `a grant is bound to vendor and product as well as the name`() {
        begin()
        gate.onResult("token-1") { PermissionOutcome.GRANTED }!!.deliver()
        assertEquals(
            OpenAuthorization.CHANGED,
            gate.authorizeOpen(identity.copy(snapshot = openPort(productId = 0xCC4B)), hasPermissionNow = true),
        )
        assertEquals(
            OpenAuthorization.NOT_GRANTED,
            gate.authorizeOpen(identity.copy(deviceName = DEVICE_B), hasPermissionNow = true),
        )
    }

    @Test
    fun `only one request may be pending`() {
        begin()
        assertEquals(UsbPermissionGate.Begin.Busy, begin("token-2"))
        // The refused second request must not have replaced the first.
        assertNull(gate.onResult("token-2") { PermissionOutcome.GRANTED })
        gate.onResult("token-1") { PermissionOutcome.GRANTED }!!.deliver()
        assertEquals(listOf(PermissionOutcome.GRANTED), outcomes)
    }

    @Test
    fun `timeout resolves once and only for its own token`() {
        begin()
        assertNull(gate.onTimeout("token-0"))
        gate.onTimeout("token-1")!!.deliver()
        assertNull(gate.onTimeout("token-1"))
        assertNull(gate.onResult("token-1") { PermissionOutcome.GRANTED })
        assertEquals(listOf(PermissionOutcome.TIMED_OUT), outcomes)
    }

    @Test
    fun `an abandoned request frees the gate`() {
        begin()
        gate.abandon("token-1")
        assertNull(gate.onResult("token-1") { PermissionOutcome.GRANTED })
        assertTrue(begin("token-2") is UsbPermissionGate.Begin.Started)
    }

    @Test
    fun `evicting a tracked name cannot resurrect a grant made before its detach`() {
        val small = UsbPermissionGate(maxTrackedDevices = 1)
        small.begin(identity, "t") {}
        small.onResult("t") { PermissionOutcome.GRANTED }!!.deliver()
        small.onAttachmentChanged(DEVICE_A) // generation 1 for A
        small.begin(identity, "t2") {}
        small.onResult("t2") { PermissionOutcome.GRANTED }!!.deliver() // grant at generation 1
        small.onAttachmentChanged(DEVICE_B) // evicts A; floor becomes 1
        assertEquals(OpenAuthorization.AUTHORIZED, small.authorizeOpen(identity, hasPermissionNow = true))
        small.onAttachmentChanged(DEVICE_A) // generation 3, grant dropped
        small.onAttachmentChanged(DEVICE_B) // evicts A again; floor becomes 3
        assertEquals(3L, small.attachGenerationOf(DEVICE_A))
        assertEquals(OpenAuthorization.NOT_GRANTED, small.authorizeOpen(identity, hasPermissionNow = true))
    }

    @Test
    fun `release once runs its action a single time`() {
        var runs = 0
        val once = ReleaseOnce { runs += 1 }
        once.release()
        once.release()
        assertEquals(1, runs)
    }
}
