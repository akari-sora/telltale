package com.cbstudio.telltale.usb

import org.junit.Assert.*
import org.junit.Test

class UsbHandleValidationTest {
    // Synthetic standard USB records in wire order: one 48-byte configuration,
    // two interfaces, and the three endpoint descriptors in PROTOCOL.md section 1.
    private val raw = intArrayOf(
        18, 1, 0x10, 1, 2, 0, 0, 64, 3, 4, 0x4d, 0xcc, 0, 1, 0, 0, 0, 1,
        9, 2, 48, 0, 2, 1, 0, 0x80, 50,
        9, 4, 0, 0, 1, 2, 2, 1, 0,
        7, 5, 0x81, 3, 16, 0, 1,
        9, 4, 1, 0, 2, 10, 0, 0, 0,
        7, 5, 0x02, 2, 64, 0, 0,
        7, 5, 0x82, 2, 64, 0, 0,
    ).map(Int::toByte).toByteArray()
    private val expected = HostDevice(DEVICE_A, openPort(), 7, UsbDeviceNode(1, 11, 21))
    private var claims = 0
    private var closes = 0

    private fun open(
        attached: HostDevice? = expected,
        node: UsbDeviceNode? = UsbDeviceNode(1, 11, 21),
        fdId: Int = 7,
        bytes: ByteArray? = raw,
        claim: () -> Boolean = { true },
    ): HostOpen = claimVerifiedHandle(
        expected, { attached }, { fdId }, { node }, { bytes },
        { claims++; claim() }, { FakePort() }, { closes++ },
    )

    @Test
    fun `matching fd descriptors device id and kernel node allow exactly one claim`() {
        assertTrue(open() is HostOpen.Opened)
        assertEquals(1, claims)
        assertEquals(0, closes)
    }

    @Test
    fun `identity ambiguity closes the fd before claim`() {
        val failures = listOf(
            open(attached = null), open(attached = expected.copy(deviceId = 8)),
            open(fdId = 8), open(node = null), open(node = UsbDeviceNode(1, 12, 21)),
            open(bytes = null), open(bytes = raw.copyOf(26)),
        )
        assertEquals(List(7) { "deviceChanged" }, failures.map { (it as HostOpen.Failed).reason })
        assertEquals(7, closes)
        assertEquals(0, claims)
    }

    @Test
    fun `raw fd mismatch or truncated descriptor never borrows the enumerated endpoints`() {
        // VID, PID, config count/length/value, CDC alternate/class/count and OUT/IN address/type/size.
        for (offset in listOf(8, 10, 17, 20, 22, 23, 46, 47, 48, 54, 55, 56, 61, 63)) {
            val changed = raw.clone()
            changed[offset] = (changed[offset] + 1).toByte()
            assertFalse("offset $offset", rawDescriptorsMatch(changed, openPort()))
        }
        for (length in listOf(0, 1, 6, 8, 255)) {
            assertFalse(rawDescriptorsMatch(raw.clone().also { it[59] = length.toByte() }, openPort()))
        }
        assertFalse(rawDescriptorsMatch(raw + 0, openPort()))
    }

    @Test
    fun `false or throwing claims close the handle exactly once apiece`() {
        assertEquals("claimFailed", (open(claim = { false }) as HostOpen.Failed).reason)
        assertEquals("claimFailed", (open(claim = { throw IllegalStateException() }) as HostOpen.Failed).reason)
        assertEquals(2, closes)
        assertEquals(2, claims)
    }

    @Test
    fun `access queries distinguish absence denial and failed observation`() {
        assertNull(probeUsbAccess(expected, { expected }, { true }))
        assertEquals(ClosureCause.DETACHED, probeUsbAccess(expected, { null }, { true }))
        assertEquals(ClosureCause.PERMISSION_REVOKED, probeUsbAccess(expected, { expected }, { false }))
        assertEquals(ClosureCause.IO_FAILURE, probeUsbAccess(expected, { throw IllegalStateException() }, { true }))
        assertEquals(ClosureCause.IO_FAILURE, probeUsbAccess(expected, { expected }, { throw SecurityException() }))
        assertEquals(ClosureCause.IO_FAILURE, probeUsbAccess(expected, { expected.copy(node = null) }, { true }))
    }

    @Test
    fun `a permission token is part of the Intent action even if the process counter restarts`() {
        assertEquals("com.cbstudio.telltale.usb.OPENPORT_PERMISSION.first", permissionAction("first"))
        assertEquals("com.cbstudio.telltale.usb.OPENPORT_PERMISSION.second", permissionAction("second"))
    }
}
