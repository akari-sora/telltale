package com.cbstudio.telltale.usb

/**
 * Decides, from descriptors alone, whether an attached USB device is an
 * OpenPort 2.0 this app may claim.
 *
 * Pure Kotlin with no `android.*` reference, so the whole decision is
 * unit-tested on the JVM; the Android shell only copies descriptor fields
 * into a [UsbDescriptorSnapshot].
 *
 * Device facts come from bisak/openport-j2534@343fc1b5 (GPL-3.0-or-later),
 * `src/op_usb.c` lines 57-63 (ids) and `docs/PROTOCOL.md` section 1 (the
 * interface layout). Only those facts are used; the matching rules here are
 * stricter than upstream's `find_bulk_interface`, which takes the first
 * bulk pair of any non-storage interface.
 */
internal data class UsbEndpointSnapshot(
    val address: Int,
    val type: Int,
    val direction: Int,
    val maxPacketSize: Int,
)

internal data class UsbInterfaceSnapshot(
    val id: Int,
    val interfaceClass: Int,
    val subclass: Int,
    val protocol: Int,
    val endpoints: List<UsbEndpointSnapshot>,
    val alternateSetting: Int,
)

internal data class UsbDescriptorSnapshot(
    val vendorId: Int,
    val productId: Int,
    val interfaces: List<UsbInterfaceSnapshot>,
    val configurationIds: List<Int>,
)

/** Why a device is not claimable. [code] is the stable wire value. */
internal enum class MatchRefusal(val code: String) {
    NOT_OPENPORT("notOpenPort"),
    BOOTLOADER_MODE("bootloaderMode"),
    STORAGE_MODE_REMOVE_SD_CARD("storageModeRemoveSdCard"),
    DATA_INTERFACE_MISSING("dataInterfaceMissing"),
    ENDPOINTS_UNEXPECTED("endpointsUnexpected"),
}

internal sealed interface MatchResult {
    data class Match(
        val dataInterfaceId: Int,
        val bulkInAddress: Int,
        val bulkOutAddress: Int,
        val maxPacket: Int,
    ) : MatchResult

    data class Refused(val reason: MatchRefusal) : MatchResult
}

internal object OpenPortDeviceMatcher {
    /** FTDI's vendor id. Tactrix ships under it, and so do countless serial cables. */
    const val VENDOR_ID = 0x0403
    const val PRODUCT_ID_OPENPORT = 0xCC4D
    const val PRODUCT_ID_STORAGE = 0xCC4C
    const val PRODUCT_ID_BOOTLOADER = 0xCC4B

    private const val CLASS_CDC_DATA = 0x0A
    private const val ENDPOINT_TYPE_BULK = 2
    private const val DIRECTION_IN = 0x80
    private const val DIRECTION_OUT = 0x00
    private const val MAX_PACKET_CEILING = 1024

    /**
     * Whether the ids alone say "this is some mode of an OpenPort". Used to
     * decide what may be listed to Dart at all: an unrelated FTDI cable is
     * never reported, not even as a refusal.
     */
    fun isOpenPortFamily(vendorId: Int, productId: Int): Boolean =
        vendorId == VENDOR_ID && (
            productId == PRODUCT_ID_OPENPORT ||
                productId == PRODUCT_ID_STORAGE ||
                productId == PRODUCT_ID_BOOTLOADER
            )

    fun match(device: UsbDescriptorSnapshot): MatchResult {
        if (device.vendorId != VENDOR_ID) return refused(MatchRefusal.NOT_OPENPORT)
        when (device.productId) {
            PRODUCT_ID_BOOTLOADER -> return refused(MatchRefusal.BOOTLOADER_MODE)
            PRODUCT_ID_STORAGE -> return refused(MatchRefusal.STORAGE_MODE_REMOVE_SD_CARD)
            PRODUCT_ID_OPENPORT -> Unit
            else -> return refused(MatchRefusal.NOT_OPENPORT)
        }
        if (device.configurationIds != listOf(1)) return refused(MatchRefusal.ENDPOINTS_UNEXPECTED)
        val dataInterfaces = device.interfaces.filter { it.interfaceClass == CLASS_CDC_DATA }
        if (dataInterfaces.isEmpty()) return refused(MatchRefusal.DATA_INTERFACE_MISSING)
        // Two CDC-data entries (a second interface, or an alternate setting,
        // which Android lists as a second entry with the same id) would make
        // "the" data interface a guess.
        if (dataInterfaces.size != 1) return refused(MatchRefusal.ENDPOINTS_UNEXPECTED)
        val data = dataInterfaces.single()
        if (data.id !in 0..255 || data.alternateSetting != 0 || device.interfaces.count { it.id == data.id } != 1) {
            return refused(MatchRefusal.ENDPOINTS_UNEXPECTED)
        }
        if (data.endpoints.size != 2) return refused(MatchRefusal.ENDPOINTS_UNEXPECTED)
        if (data.endpoints.any { !isWellFormedBulk(it) }) {
            return refused(MatchRefusal.ENDPOINTS_UNEXPECTED)
        }
        val ins = data.endpoints.filter { it.direction == DIRECTION_IN }
        val outs = data.endpoints.filter { it.direction == DIRECTION_OUT }
        if (ins.size != 1 || outs.size != 1) return refused(MatchRefusal.ENDPOINTS_UNEXPECTED)
        return MatchResult.Match(
            dataInterfaceId = data.id,
            bulkInAddress = ins.single().address,
            bulkOutAddress = outs.single().address,
            maxPacket = ins.single().maxPacketSize,
        )
    }

    private fun isWellFormedBulk(endpoint: UsbEndpointSnapshot): Boolean {
        if (endpoint.type != ENDPOINT_TYPE_BULK) return false
        if (endpoint.direction != DIRECTION_IN && endpoint.direction != DIRECTION_OUT) return false
        if (endpoint.address != 0x82 && endpoint.address != 0x02) return false
        // Bit 7 of the address is the direction; a descriptor where the two
        // disagree is malformed and is not interpreted either way.
        if ((endpoint.address and DIRECTION_IN) != endpoint.direction) return false
        return endpoint.maxPacketSize in 1..MAX_PACKET_CEILING
    }

    private fun refused(reason: MatchRefusal): MatchResult = MatchResult.Refused(reason)
}
