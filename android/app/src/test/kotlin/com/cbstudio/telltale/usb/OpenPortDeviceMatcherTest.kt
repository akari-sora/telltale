package com.cbstudio.telltale.usb

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class OpenPortDeviceMatcherTest {
    private fun refusal(device: UsbDescriptorSnapshot): MatchRefusal =
        (OpenPortDeviceMatcher.match(device) as MatchResult.Refused).reason

    @Test
    fun `the measured OpenPort layout matches with addresses read from its descriptors`() {
        // Expected values are the PROTOCOL.md section 1 table, typed by hand.
        assertEquals(
            MatchResult.Match(dataInterfaceId = 1, bulkInAddress = 0x82, bulkOutAddress = 0x02, maxPacket = 64),
            OpenPortDeviceMatcher.match(openPort()),
        )
    }

    @Test
    fun `a different bulk pair is refused even when both endpoints are valid`() {
        val moved = openPort(
            interfaces = listOf(
                COMM_INTERFACE,
                dataInterface(
                    UsbEndpointSnapshot(0x85, TYPE_BULK, DIR_IN, 512),
                    UsbEndpointSnapshot(0x04, TYPE_BULK, DIR_OUT, 512),
                    id = 3,
                ),
            ),
        )
        assertEquals(MatchRefusal.ENDPOINTS_UNEXPECTED, refusal(moved))
    }

    @Test
    fun `the FTDI vendor id alone never matches`() {
        // 0x6001 is the FT232R, the commonest device under this vendor id.
        assertEquals(MatchRefusal.NOT_OPENPORT, refusal(openPort(productId = 0x6001)))
        assertFalse(OpenPortDeviceMatcher.isOpenPortFamily(VID, 0x6001))
    }

    @Test
    fun `the product id under another vendor never matches`() {
        assertEquals(MatchRefusal.NOT_OPENPORT, refusal(openPort(vendorId = 0x0404)))
        assertFalse(OpenPortDeviceMatcher.isOpenPortFamily(0x0404, PID))
    }

    @Test
    fun `bootloader and storage modes are named, not matched`() {
        assertEquals(MatchRefusal.BOOTLOADER_MODE, refusal(openPort(productId = 0xCC4B)))
        assertEquals(MatchRefusal.STORAGE_MODE_REMOVE_SD_CARD, refusal(openPort(productId = 0xCC4C)))
        assertTrue(OpenPortDeviceMatcher.isOpenPortFamily(VID, 0xCC4B))
        assertTrue(OpenPortDeviceMatcher.isOpenPortFamily(VID, 0xCC4C))
        assertTrue(OpenPortDeviceMatcher.isOpenPortFamily(VID, 0xCC4D))
    }

    @Test
    fun `right ids with no CDC data interface are refused`() {
        // A vendor-class (0xFF) interface with a perfect bulk pair is still not the data interface.
        val device = openPort(interfaces = listOf(COMM_INTERFACE, dataInterface(BULK_OUT, BULK_IN, interfaceClass = 0xFF)))
        assertEquals(MatchRefusal.DATA_INTERFACE_MISSING, refusal(device))
        assertEquals(MatchRefusal.DATA_INTERFACE_MISSING, refusal(openPort(interfaces = emptyList())))
    }

    @Test
    fun `two bulk IN endpoints are refused`() {
        val device = openPort(
            interfaces = listOf(
                dataInterface(BULK_OUT, BULK_IN, UsbEndpointSnapshot(0x83, TYPE_BULK, DIR_IN, 64)),
            ),
        )
        assertEquals(MatchRefusal.ENDPOINTS_UNEXPECTED, refusal(device))
        val twoInsNoOut = openPort(
            interfaces = listOf(dataInterface(BULK_IN, UsbEndpointSnapshot(0x83, TYPE_BULK, DIR_IN, 64))),
        )
        assertEquals(MatchRefusal.ENDPOINTS_UNEXPECTED, refusal(twoInsNoOut))
    }

    @Test
    fun `a missing OUT or IN endpoint is refused`() {
        assertEquals(MatchRefusal.ENDPOINTS_UNEXPECTED, refusal(openPort(interfaces = listOf(dataInterface(BULK_IN)))))
        assertEquals(MatchRefusal.ENDPOINTS_UNEXPECTED, refusal(openPort(interfaces = listOf(dataInterface(BULK_OUT)))))
    }

    @Test
    fun `a non-bulk endpoint on the data interface is refused`() {
        val device = openPort(
            interfaces = listOf(dataInterface(BULK_OUT, UsbEndpointSnapshot(0x82, TYPE_INTERRUPT, DIR_IN, 64))),
        )
        assertEquals(MatchRefusal.ENDPOINTS_UNEXPECTED, refusal(device))
    }

    @Test
    fun `an endpoint whose address contradicts its direction is refused`() {
        val device = openPort(
            interfaces = listOf(dataInterface(BULK_OUT, UsbEndpointSnapshot(0x02, TYPE_BULK, DIR_IN, 64))),
        )
        assertEquals(MatchRefusal.ENDPOINTS_UNEXPECTED, refusal(device))
    }

    @Test
    fun `endpoint zero and a second use of the data interface id are refused`() {
        for (pair in listOf(
            listOf(BULK_IN, BULK_OUT.copy(address = 0)),
            listOf(BULK_IN.copy(address = 0x80), BULK_OUT),
            listOf(BULK_IN, BULK_OUT.copy(address = 0x12)),
        )) {
            assertEquals(MatchRefusal.ENDPOINTS_UNEXPECTED, refusal(openPort(interfaces = listOf(dataInterface(*pair.toTypedArray())))))
        }
        val ambiguous = openPort(interfaces = listOf(COMM_INTERFACE.copy(id = 1), dataInterface(BULK_OUT, BULK_IN)))
        assertEquals(MatchRefusal.ENDPOINTS_UNEXPECTED, refusal(ambiguous))
    }

    @Test
    fun `only the single supported configuration and default data alternate qualify`() {
        for (ids in listOf(emptyList(), listOf(2), listOf(1, 2))) {
            assertEquals(MatchRefusal.ENDPOINTS_UNEXPECTED, refusal(openPort().copy(configurationIds = ids)))
        }
        val alternate = dataInterface(BULK_OUT, BULK_IN).copy(alternateSetting = 1)
        assertEquals(MatchRefusal.ENDPOINTS_UNEXPECTED, refusal(openPort(interfaces = listOf(alternate))))
    }

    @Test
    fun `a zero or absurd max packet size is refused`() {
        for (size in listOf(0, -1, 1025)) {
            val device = openPort(
                interfaces = listOf(dataInterface(BULK_OUT, UsbEndpointSnapshot(0x82, TYPE_BULK, DIR_IN, size))),
            )
            assertEquals("size $size", MatchRefusal.ENDPOINTS_UNEXPECTED, refusal(device))
        }
    }

    @Test
    fun `two CDC data interfaces are refused rather than choosing the first`() {
        val device = openPort(
            interfaces = listOf(dataInterface(BULK_OUT, BULK_IN, id = 1), dataInterface(BULK_OUT, BULK_IN, id = 2)),
        )
        assertEquals(MatchRefusal.ENDPOINTS_UNEXPECTED, refusal(device))
    }
}
