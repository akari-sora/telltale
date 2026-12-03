package com.cbstudio.telltale.usb

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.hardware.usb.UsbDevice
import android.hardware.usb.UsbDeviceConnection
import android.hardware.usb.UsbEndpoint
import android.hardware.usb.UsbInterface
import android.hardware.usb.UsbManager
import android.hardware.usb.UsbRequest
import android.os.Build
import android.os.ParcelFileDescriptor
import android.os.SystemClock
import android.system.Os
import android.system.OsConstants
import android.system.StructStat
import androidx.annotation.RequiresApi
import androidx.core.content.ContextCompat
import androidx.core.content.IntentCompat
import java.nio.ByteBuffer
import java.util.concurrent.Executor
import java.util.concurrent.TimeoutException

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
internal class AndroidUsbHost(context: Context, private val release: Executor) : UsbHost {
    private val app: Context = context.applicationContext

    private fun manager(): UsbManager? = app.getSystemService(Context.USB_SERVICE) as? UsbManager

    override fun isAvailable(): Boolean {
        val packages = app.packageManager
        // A watch reports no USB host, but the form factor is checked first
        // so the answer does not depend on what a vendor's watch declares.
        if (packages.hasSystemFeature(PackageManager.FEATURE_WATCH)) return false
        if (!packages.hasSystemFeature(PackageManager.FEATURE_USB_HOST)) return false
        return manager() != null
    }

    private fun attached(): Collection<UsbDevice> = checkNotNull(manager()).deviceList.values

    private fun find(deviceName: String): UsbDevice? = attached().singleOrNull { it.deviceName == deviceName }

    override fun devices(): List<HostDevice> = attached()
        .filter { OpenPortDeviceMatcher.isOpenPortFamily(it.vendorId, it.productId) }
        .map(::describe)

    private fun node(stat: StructStat): UsbDeviceNode? =
        if (OsConstants.S_ISCHR(stat.st_mode) && stat.st_ino != 0L) {
            UsbDeviceNode(stat.st_dev, stat.st_ino, stat.st_rdev)
        } else null

    private fun describe(device: UsbDevice): HostDevice {
        val configs = (0 until device.configurationCount).map(device::getConfiguration)
        val interfaces = configs.flatMap { config ->
            (0 until config.interfaceCount).map { snapshot(config.getInterface(it)) }
        }
        val descriptors = UsbDescriptorSnapshot(device.vendorId, device.productId, interfaces, configs.map { it.id })
        val identity = try {
            node(Os.stat(device.deviceName))
        } catch (_: Exception) {
            null
        }
        return HostDevice(device.deviceName, descriptors, device.deviceId, identity)
    }

    private fun snapshot(iface: UsbInterface) = UsbInterfaceSnapshot(
        iface.id, iface.interfaceClass, iface.interfaceSubclass, iface.interfaceProtocol,
        (0 until iface.endpointCount).map { index ->
            val ep = iface.getEndpoint(index)
            UsbEndpointSnapshot(ep.address, ep.type, ep.direction, ep.maxPacketSize)
        },
        iface.alternateSetting,
    )

    override fun accessFailure(expected: HostDevice): ClosureCause? {
        var device: UsbDevice? = null
        return probeUsbAccess(expected, {
            device = find(expected.deviceName)
            device?.let(::describe)
        }, { checkNotNull(manager()).hasPermission(checkNotNull(device)) })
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
     * The random token is part of the action used by Intent.filterEquals, including
     * across process restarts. No request-code counter or mutable fill-in extras are needed.
     */
    override fun requestPermission(
        expected: HostDevice,
        token: String,
        onResult: (String?) -> Unit,
    ): ReleaseOnce? {
        val usb = manager() ?: return null
        val device = find(expected.deviceName) ?: return null
        if (describe(device) != expected) return null
        val action = permissionAction(token)
        val receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context, intent: Intent) {
                if (intent.action == action) onResult(token)
            }
        }
        ContextCompat.registerReceiver(
            app,
            receiver,
            IntentFilter(action),
            ContextCompat.RECEIVER_NOT_EXPORTED,
        )
        var pending: PendingIntent? = null
        val registration = ReleaseOnce {
            release.execute {
                try {
                    pending?.cancel()
                } finally {
                    try {
                        app.unregisterReceiver(receiver)
                    } catch (_: IllegalArgumentException) {
                        // The receiver was already released.
                    }
                }
            }
        }
        return try {
            val intent = Intent(action).setPackage(app.packageName)
            pending = PendingIntent.getBroadcast(
                app,
                0,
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

    override fun open(expected: HostDevice, match: MatchResult.Match): HostOpen {
        // requestWait() on API 24-25 has no timeout. A bounded read/reap is required.
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return HostOpen.Failed("openFailed", "bounded_wait_unavailable")
        val usb = manager() ?: return HostOpen.Failed("usbHostUnavailable")
        val device = find(expected.deviceName) ?: return HostOpen.Failed("deviceNotFound")
        if (describe(device) != expected) return HostOpen.Failed("deviceChanged")
        val config = device.getConfiguration(0)
        val iface = (0 until config.interfaceCount).map(config::getInterface).singleOrNull {
            it.id == match.dataInterfaceId && it.alternateSetting == 0
        } ?: return HostOpen.Failed("deviceChanged")
        val endpoints = (0 until iface.endpointCount).map(iface::getEndpoint)
        val bulkIn = endpoints.singleOrNull { it.address == match.bulkInAddress } ?: return HostOpen.Failed("deviceChanged")
        val bulkOut = endpoints.singleOrNull { it.address == match.bulkOutAddress } ?: return HostOpen.Failed("deviceChanged")
        val connection = usb.openDevice(device) ?: return HostOpen.Failed("openFailed")
        return claimVerifiedHandle(
            expected,
            current = { find(expected.deviceName)?.let(::describe) },
            openedDeviceId = {
                val name = Os.readlink("/proc/self/fd/${connection.fileDescriptor}")
                if (name == expected.deviceName) UsbDevice.getDeviceId(name) else -1
            },
            openedNode = {
                ParcelFileDescriptor.fromFd(connection.fileDescriptor).use { node(Os.fstat(it.fileDescriptor)) }
            },
            descriptors = { connection.rawDescriptors },
            claim = { connection.claimInterface(iface, true) },
            port = { AndroidBulkPort(connection, iface, bulkIn, bulkOut) },
            closeConnection = connection::close,
        )
    }
}

internal fun permissionAction(token: String): String = "com.cbstudio.telltale.usb.OPENPORT_PERMISSION.$token"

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
@RequiresApi(Build.VERSION_CODES.O)
private class AndroidBulkPort(
    private val connection: UsbDeviceConnection,
    private val dataInterface: UsbInterface,
    private val bulkIn: UsbEndpoint,
    private val bulkOut: UsbEndpoint,
) : BulkPort {
    private val requests = UsbReadRequests<UsbRequest>({ it.cancel() }, UsbRequest::close)
    private var posted = false

    override fun read(): ReadOutcome {
        if (requests.stopping) return ReadOutcome.Stopped
        if (!posted) {
            posted = true
            repeat(RX_REQUESTS) {
                val failure = requests.post(::UsbRequest, { request ->
                    request.clientData = ByteBuffer.allocateDirect(RX_REQUEST_BYTES)
                    request.initialize(connection, bulkIn)
                }, ::queue)
                if (failure != null) return ReadOutcome.Failed(failure)
            }
        }
        val request = try {
            connection.requestWait(RX_WAIT_MS)
        } catch (_: TimeoutException) {
            return ReadOutcome.Idle
        } ?: return ReadOutcome.Failed("rx_wait_failed")
        if (!requests.completed(request)) return ReadOutcome.Failed("rx_foreign_request")
        if (requests.stopping) return ReadOutcome.Stopped
        val buffer = request.clientData as ByteBuffer
        val bytes = ByteArray(buffer.position())
        buffer.flip()
        buffer.get(bytes)
        if (!requests.enqueue(request, ::queue)) {
            return if (requests.stopping) ReadOutcome.Stopped else ReadOutcome.Failed("rx_requeue_failed")
        }
        return ReadOutcome.Data(bytes)
    }

    private fun queue(request: UsbRequest): Boolean {
        val buffer = request.clientData as ByteBuffer
        buffer.clear()
        return request.queue(buffer)
    }

    override fun write(buffer: ByteArray, offset: Int, length: Int, timeoutMs: Int): Int =
        connection.bulkTransfer(bulkOut, buffer, offset, length, timeoutMs.coerceAtLeast(1))

    override fun stop() = requests.stop()

    override fun close() {
        requests.release({ SystemClock.elapsedRealtime() }, RX_WAIT_MS, connection::requestWait) {
            try {
                connection.releaseInterface(dataInterface)
            } catch (_: RuntimeException) {
                // The interface can disappear on detach. Closing the fd still releases it.
            } finally {
                connection.close()
            }
        }
    }

    private companion object {
        const val RX_REQUESTS = 256
        const val RX_REQUEST_BYTES = 256
        const val RX_WAIT_MS = 1_000L
    }
}
