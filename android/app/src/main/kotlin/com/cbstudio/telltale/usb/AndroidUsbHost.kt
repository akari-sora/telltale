package com.cbstudio.telltale.usb

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.hardware.usb.UsbConstants
import android.hardware.usb.UsbDevice
import android.hardware.usb.UsbDeviceConnection
import android.hardware.usb.UsbEndpoint
import android.hardware.usb.UsbInterface
import android.hardware.usb.UsbManager
import android.hardware.usb.UsbRequest
import android.os.Build
import androidx.core.content.ContextCompat
import androidx.core.content.IntentCompat
import java.nio.ByteBuffer
import java.util.concurrent.TimeoutException
import java.util.concurrent.atomic.AtomicInteger

/**
 * The Android half of the USB seam: this whole file is the shell that the
 * JVM unit tests do not reach. It copies descriptors, shows the permission
 * dialog and moves bytes; every decision is made by the pure classes.
 *
 * It never reads the USB serial number (`UsbDevice.getSerialNumber`), never
 * issues a control transfer and never changes the configuration: it claims
 * the CDC data interface and uses its bulk pair, as upstream does over
 * libusb (bisak/openport-j2534@343fc1b5 `src/op_usb.c` lines 580-589).
 */
internal class AndroidUsbHost(context: Context) : UsbHost {
    private val app: Context = context.applicationContext
    private val requestCodes = AtomicInteger(0)

    private fun manager(): UsbManager? = app.getSystemService(Context.USB_SERVICE) as? UsbManager

    override fun isAvailable(): Boolean {
        val packages = app.packageManager
        // A watch reports no USB host, but the form factor is checked first
        // so the answer does not depend on what a vendor's watch declares.
        if (packages.hasSystemFeature(PackageManager.FEATURE_WATCH)) return false
        if (!packages.hasSystemFeature(PackageManager.FEATURE_USB_HOST)) return false
        return manager() != null
    }

    private fun attached(): Collection<UsbDevice> = try {
        manager()?.deviceList?.values ?: emptyList()
    } catch (_: RuntimeException) {
        emptyList()
    }

    private fun find(deviceName: String): UsbDevice? = attached().firstOrNull { it.deviceName == deviceName }

    override fun devices(): List<HostDevice> = attached()
        .filter { OpenPortDeviceMatcher.isOpenPortFamily(it.vendorId, it.productId) }
        .map { HostDevice(it.deviceName, snapshot(it)) }

    private fun snapshot(device: UsbDevice): UsbDescriptorSnapshot = UsbDescriptorSnapshot(
        vendorId = device.vendorId,
        productId = device.productId,
        interfaces = (0 until device.interfaceCount).map { index ->
            val usbInterface = device.getInterface(index)
            UsbInterfaceSnapshot(
                id = usbInterface.id,
                interfaceClass = usbInterface.interfaceClass,
                subclass = usbInterface.interfaceSubclass,
                protocol = usbInterface.interfaceProtocol,
                endpoints = (0 until usbInterface.endpointCount).map { endpointIndex ->
                    val endpoint = usbInterface.getEndpoint(endpointIndex)
                    UsbEndpointSnapshot(
                        address = endpoint.address,
                        type = endpoint.type,
                        direction = endpoint.direction,
                        maxPacketSize = endpoint.maxPacketSize,
                    )
                },
            )
        },
    )

    override fun hasPermission(deviceName: String): Boolean {
        val device = find(deviceName) ?: return false
        return try {
            manager()?.hasPermission(device) == true
        } catch (_: RuntimeException) {
            false
        }
    }

    override fun classifyFailure(deviceName: String): ClosureCause = when {
        find(deviceName) == null -> ClosureCause.DETACHED
        !hasPermission(deviceName) -> ClosureCause.PERMISSION_REVOKED
        else -> ClosureCause.IO_FAILURE
    }

    /**
     * The PendingIntent is explicit (package set) and IMMUTABLE, as in the
     * platform sample at
     * https://developer.android.com/develop/connectivity/usb/host
     * (read 2026-12-02). Immutable means the system cannot fill in
     * `EXTRA_PERMISSION_GRANTED`, and that is intended: the broadcast is
     * only the signal that the dialog finished, and the answer is always
     * read back with `UsbManager.hasPermission`. Nothing a sender could put
     * in the intent is trusted, so no mutable intent is needed, and the
     * targetSdk 34+ rule that a mutable PendingIntent must be explicit
     * (https://developer.android.com/about/versions/14/behavior-changes-14,
     * "Restrictions to implicit and pending intents")
     * does not come into play.
     *
     * PendingIntent identity ignores extras, so each request takes a fresh
     * request code; otherwise a second request would reuse the first one's
     * token. The receiver is NOT_EXPORTED: the PendingIntent is sent with
     * this app's own identity, so no other app can deliver this action.
     */
    override fun requestPermission(
        deviceName: String,
        token: String,
        onResult: (String?) -> Unit,
    ): ReleaseOnce? {
        val usb = manager() ?: return null
        val device = find(deviceName) ?: return null
        val receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context, intent: Intent) {
                if (intent.action == ACTION_PERMISSION) onResult(intent.getStringExtra(EXTRA_TOKEN))
            }
        }
        ContextCompat.registerReceiver(
            app,
            receiver,
            IntentFilter(ACTION_PERMISSION),
            ContextCompat.RECEIVER_NOT_EXPORTED,
        )
        val registration = ReleaseOnce {
            try {
                app.unregisterReceiver(receiver)
            } catch (_: IllegalArgumentException) {
                // Already gone with the process state; nothing left to release.
            }
        }
        return try {
            val intent = Intent(ACTION_PERMISSION).setPackage(app.packageName).putExtra(EXTRA_TOKEN, token)
            val pending = PendingIntent.getBroadcast(
                app,
                requestCodes.incrementAndGet(),
                intent,
                PendingIntent.FLAG_ONE_SHOT or PendingIntent.FLAG_IMMUTABLE,
            )
            usb.requestPermission(device, pending)
            registration
        } catch (_: RuntimeException) {
            registration.release()
            null
        }
    }

    /**
     * Registered once and kept for the life of the process, on the
     * application context. It has to outlive any single request or open:
     * the attach generation that invalidates a stale grant is only correct
     * if no detach is missed between the grant and the open.
     */
    override fun watchAttachment(onChanged: (String?) -> Unit) {
        val receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context, intent: Intent) {
                val action = intent.action
                if (action != UsbManager.ACTION_USB_DEVICE_ATTACHED &&
                    action != UsbManager.ACTION_USB_DEVICE_DETACHED
                ) {
                    return
                }
                val device = IntentCompat.getParcelableExtra(intent, UsbManager.EXTRA_DEVICE, UsbDevice::class.java)
                onChanged(device?.deviceName)
            }
        }
        val filter = IntentFilter().apply {
            addAction(UsbManager.ACTION_USB_DEVICE_ATTACHED)
            addAction(UsbManager.ACTION_USB_DEVICE_DETACHED)
        }
        ContextCompat.registerReceiver(app, receiver, filter, ContextCompat.RECEIVER_NOT_EXPORTED)
    }

    override fun open(deviceName: String, match: MatchResult.Match): HostOpen {
        val usb = manager() ?: return HostOpen.Failed("usbHostUnavailable")
        val device = find(deviceName) ?: return HostOpen.Failed("deviceNotFound")
        // Judged again on the object actually being opened, so the endpoints
        // used are the ones the matcher approved for this very device.
        if (OpenPortDeviceMatcher.match(snapshot(device)) != match) return HostOpen.Failed("deviceChanged")
        val dataInterface = (0 until device.interfaceCount).map(device::getInterface)
            .firstOrNull { it.id == match.dataInterfaceId && it.interfaceClass == UsbConstants.USB_CLASS_CDC_DATA }
            ?: return HostOpen.Failed("deviceChanged")
        val endpoints = (0 until dataInterface.endpointCount).map(dataInterface::getEndpoint)
        val bulkIn = endpoints.firstOrNull { it.address == match.bulkInAddress }
        val bulkOut = endpoints.firstOrNull { it.address == match.bulkOutAddress }
        if (bulkIn == null || bulkOut == null) return HostOpen.Failed("deviceChanged")
        val connection = try {
            usb.openDevice(device)
        } catch (_: RuntimeException) {
            null
        } ?: return HostOpen.Failed("openFailed")
        if (!connection.claimInterface(dataInterface, true)) {
            connection.close()
            return HostOpen.Failed("claimFailed")
        }
        return HostOpen.Opened(AndroidBulkPort(connection, dataInterface, bulkIn, bulkOut))
    }

    private companion object {
        const val ACTION_PERMISSION = "com.cbstudio.telltale.usb.OPENPORT_PERMISSION"
        const val EXTRA_TOKEN = "com.cbstudio.telltale.usb.extra.TOKEN"
    }
}

/**
 * The claimed bulk pair over `UsbDeviceConnection`.
 *
 * Reads are asynchronous `UsbRequest`s kept queued in number, because the
 * cable sends each record as its own packet and discards frames once about
 * 1.1 KB waits unread; with a single read posted upstream measured loss
 * (`docs/PROTOCOL.md` section 1). The count and size follow upstream's
 * `USB_RX_TRANSFERS` and `USB_RX_LEN` (`src/op_usb.c` lines 72-73).
 *
 * Writes are synchronous `bulkTransfer` calls from the single writer thread.
 * Only IN requests are ever queued, so everything `requestWait` returns is a
 * read.
 */
private class AndroidBulkPort(
    private val connection: UsbDeviceConnection,
    private val dataInterface: UsbInterface,
    private val bulkIn: UsbEndpoint,
    private val bulkOut: UsbEndpoint,
) : BulkPort {
    private val requests = ArrayList<UsbRequest>(RX_REQUESTS)

    @Volatile
    private var stopping = false
    private var posted = false
    private var deferredFailure: String? = null

    override fun read(): ReadOutcome {
        if (stopping) return ReadOutcome.Stopped
        deferredFailure?.let { return ReadOutcome.Failed(it) }
        if (!posted) {
            posted = true
            repeat(RX_REQUESTS) {
                val request = UsbRequest()
                if (!request.initialize(connection, bulkIn)) return ReadOutcome.Failed("rx_request_init_failed")
                val buffer = ByteBuffer.allocateDirect(RX_REQUEST_BYTES)
                request.clientData = buffer
                synchronized(requests) { requests.add(request) }
                if (!queue(request, buffer)) return ReadOutcome.Failed("rx_queue_failed")
            }
        }
        while (true) {
            if (stopping) return ReadOutcome.Stopped
            val request = try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    // Bounded so a close that races the wait cannot park this
                    // thread forever; a timeout only means "nothing yet".
                    connection.requestWait(RX_WAIT_MS)
                } else {
                    connection.requestWait()
                }
            } catch (_: TimeoutException) {
                continue
            } catch (_: RuntimeException) {
                return if (stopping) ReadOutcome.Stopped else ReadOutcome.Failed("rx_wait_exception")
            }
            if (stopping) return ReadOutcome.Stopped
            if (request == null) return ReadOutcome.Failed("rx_wait_failed")
            val buffer = request.clientData as? ByteBuffer ?: return ReadOutcome.Failed("rx_foreign_request")
            val bytes = ByteArray(buffer.position())
            buffer.flip()
            buffer.get(bytes)
            // Reposted before returning, so the endpoint is never short of
            // a waiting read while the bytes travel to the queue.
            if (!queue(request, buffer) && !stopping) deferredFailure = "rx_requeue_failed"
            return ReadOutcome.Data(bytes)
        }
    }

    private fun queue(request: UsbRequest, buffer: ByteBuffer): Boolean {
        buffer.clear()
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                request.queue(buffer)
            } else {
                @Suppress("DEPRECATION")
                request.queue(buffer, RX_REQUEST_BYTES)
            }
        } catch (_: RuntimeException) {
            false
        }
    }

    override fun write(buffer: ByteArray, offset: Int, length: Int, timeoutMs: Int): Int =
        // A timeout of 0 means "wait forever" to this call; the write loop
        // never passes less than 1, and this keeps that true here as well.
        connection.bulkTransfer(bulkOut, buffer, offset, length, timeoutMs.coerceAtLeast(1))

    override fun close() {
        stopping = true
        // Cancelling completes the waiting reads, which is what wakes the
        // reader on API levels whose requestWait has no timeout.
        val queued = synchronized(requests) { ArrayList(requests) }
        for (request in queued) {
            try {
                request.cancel()
            } catch (_: RuntimeException) {
                // The connection is going away regardless.
            }
        }
        try {
            connection.releaseInterface(dataInterface)
        } catch (_: RuntimeException) {
            // Detached devices refuse; close below still frees the handle.
        }
        connection.close()
    }

    private companion object {
        const val RX_REQUESTS = 256
        const val RX_REQUEST_BYTES = 256
        const val RX_WAIT_MS = 1_000L
    }
}
