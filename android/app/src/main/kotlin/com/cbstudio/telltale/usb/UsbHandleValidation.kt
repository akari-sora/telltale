package com.cbstudio.telltale.usb

/** Compare the standard descriptors returned by the opened fd with the enumerated USB tree. */
internal fun rawDescriptorsMatch(raw: ByteArray?, expected: UsbDescriptorSnapshot): Boolean {
    if (raw == null || raw.size !in 27..(18 + 0xffff) || expected.configurationIds != listOf(1)) return false
    fun byte(at: Int) = raw[at].toInt() and 0xff
    fun word(at: Int) = byte(at) or (byte(at + 1) shl 8)
    if (byte(0) != 18 || byte(1) != 1 || byte(17) != 1 ||
        word(8) != expected.vendorId || word(10) != expected.productId
    ) return false
    if (byte(18) != 9 || byte(19) != 2 || word(20) != raw.size - 18 ||
        byte(22) != expected.interfaces.distinctBy { it.id }.size || byte(23) != 1
    ) return false

    var offset = 27
    var interfaceIndex = 0
    var endpoints: List<UsbEndpointSnapshot> = emptyList()
    var endpointIndex = 0
    while (offset < raw.size) {
        if (raw.size - offset < 2) return false
        val length = byte(offset)
        if (length < 2 || length > raw.size - offset) return false
        when (byte(offset + 1)) {
            1, 2 -> return false
            4 -> {
                if (length < 9 || endpointIndex != endpoints.size) return false
                val iface = expected.interfaces.getOrNull(interfaceIndex++) ?: return false
                if (byte(offset + 2) != iface.id || byte(offset + 3) != iface.alternateSetting ||
                    byte(offset + 4) != iface.endpoints.size || byte(offset + 5) != iface.interfaceClass ||
                    byte(offset + 6) != iface.subclass || byte(offset + 7) != iface.protocol
                ) return false
                endpoints = iface.endpoints
                endpointIndex = 0
            }
            5 -> {
                if (length < 7) return false
                val ep = endpoints.getOrNull(endpointIndex++) ?: return false
                if (byte(offset + 2) != ep.address || (byte(offset + 3) and 3) != ep.type ||
                    word(offset + 4) != ep.maxPacketSize
                ) return false
            }
        }
        offset += length
    }
    return interfaceIndex == expected.interfaces.size && endpointIndex == endpoints.size
}

/** Owns the newly opened connection until verification and claim have both completed. */
internal fun claimVerifiedHandle(
    expected: HostDevice,
    current: () -> HostDevice?,
    openedDeviceId: () -> Int,
    openedNode: () -> UsbDeviceNode?,
    descriptors: () -> ByteArray?,
    claim: () -> Boolean,
    port: () -> BulkPort,
    closeConnection: () -> Unit,
): HostOpen {
    var reason = "deviceChanged"
    val result = try {
        if (expected.node == null || current() != expected || openedDeviceId() != expected.deviceId ||
            openedNode() != expected.node ||
            !rawDescriptorsMatch(descriptors(), expected.snapshot)
        ) {
            HostOpen.Failed(reason)
        } else {
            reason = "claimFailed"
            if (claim()) HostOpen.Opened(port()) else HostOpen.Failed(reason)
        }
    } catch (_: Exception) {
        HostOpen.Failed(reason)
    }
    if (result is HostOpen.Failed) {
        try {
            closeConnection()
        } catch (_: RuntimeException) {
            return HostOpen.Failed(result.reason, "release_unconfirmed", released = false)
        }
    }
    return result
}
