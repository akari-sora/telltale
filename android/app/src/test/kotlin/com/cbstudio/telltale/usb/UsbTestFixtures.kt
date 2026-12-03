package com.cbstudio.telltale.usb

import org.junit.Assert.assertTrue
import org.junit.Assert.fail
import java.util.concurrent.ConcurrentLinkedQueue
import java.util.concurrent.CopyOnWriteArrayList
import java.util.concurrent.Executor
import java.util.concurrent.LinkedBlockingQueue
import java.util.concurrent.Semaphore
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicInteger
import java.util.concurrent.atomic.AtomicLong

// Descriptor values of a real OpenPort 2.0, hand-copied from
// bisak/openport-j2534@343fc1b5 docs/PROTOCOL.md section 1 ("USB layer [V]"):
//   interface 0  class 0x02 sub 0x02 proto 0x01, endpoint 0x81 interrupt IN 16 bytes
//   interface 1  class 0x0a,                    endpoint 0x02 bulk OUT 64, 0x82 bulk IN 64
internal const val VID = 0x0403
internal const val PID = 0xCC4D
internal const val TYPE_BULK = 2
internal const val TYPE_INTERRUPT = 3
internal const val DIR_IN = 0x80
internal const val DIR_OUT = 0x00

internal val COMM_INTERFACE = UsbInterfaceSnapshot(
    id = 0, interfaceClass = 0x02, subclass = 0x02, protocol = 0x01,
    endpoints = listOf(UsbEndpointSnapshot(0x81, TYPE_INTERRUPT, DIR_IN, 16)), alternateSetting = 0,
)
internal val BULK_OUT = UsbEndpointSnapshot(0x02, TYPE_BULK, DIR_OUT, 64)
internal val BULK_IN = UsbEndpointSnapshot(0x82, TYPE_BULK, DIR_IN, 64)

internal fun dataInterface(vararg endpoints: UsbEndpointSnapshot, id: Int = 1, interfaceClass: Int = 0x0A) =
    UsbInterfaceSnapshot(id, interfaceClass, 0, 0, endpoints.toList(), 0)

internal fun openPort(
    vendorId: Int = VID,
    productId: Int = PID,
    interfaces: List<UsbInterfaceSnapshot> = listOf(COMM_INTERFACE, dataInterface(BULK_OUT, BULK_IN)),
) = UsbDescriptorSnapshot(vendorId, productId, interfaces, listOf(1))

/** Opaque synthetic names; deliberately not shaped like a device path. */
internal const val DEVICE_A = "usb-test-device-A"
internal const val DEVICE_B = "usb-test-device-B"

/** Runs tasks in submission order on the test thread, like the main looper. */
internal class QueueExecutor : Executor {
    private val tasks = LinkedBlockingQueue<Runnable>()

    override fun execute(command: Runnable) {
        tasks.add(command)
    }

    fun runAll(): Int {
        var ran = 0
        while (true) {
            val task = tasks.poll() ?: return ran
            task.run()
            ran += 1
        }
    }

    /** Blocks for the next task; the bound only turns a hang into a failure. */
    fun runUntil(condition: () -> Boolean) {
        val deadline = System.nanoTime() + TimeUnit.SECONDS.toNanos(10)
        while (!condition()) {
            val task = tasks.poll(deadline - System.nanoTime(), TimeUnit.NANOSECONDS)
            if (task == null) {
                fail("condition not reached")
                return
            }
            task.run()
        }
    }
}

internal val INLINE = Executor { it.run() }

internal class ManualExecutor : Executor {
    private val tasks = ConcurrentLinkedQueue<Runnable>()

    override fun execute(command: Runnable) {
        tasks.add(command)
    }

    fun runAll() {
        while (true) (tasks.poll() ?: return).run()
    }
}

internal class FakeClock(start: Long = 1_000) : MonotonicClock {
    val now = AtomicLong(start)

    override fun nowMs(): Long = now.get()
}

internal data class WriteCall(val firstByte: Byte, val offset: Int, val length: Int, val timeoutMs: Int)

internal class FakePort : BulkPort {
    val reads = LinkedBlockingQueue<ReadOutcome>()
    private val readCalls = Semaphore(0)
    val closeCalls = AtomicInteger(0)
    val writeCalls = CopyOnWriteArrayList<WriteCall>()

    @Volatile
    var onWrite: (WriteCall) -> Int = { it.length }

    override fun read(): ReadOutcome {
        readCalls.release()
        return reads.take()
    }

    /** After the n-th read call begins, the n-1 outcomes before it are fully handled. */
    fun awaitReadCalls(count: Int) {
        assertTrue("reader did not ask for read $count", readCalls.tryAcquire(count, 10, TimeUnit.SECONDS))
    }

    override fun write(buffer: ByteArray, offset: Int, length: Int, timeoutMs: Int): Int {
        val call = WriteCall(buffer[0], offset, length, timeoutMs)
        writeCalls.add(call)
        return onWrite(call)
    }

    override fun stop() { reads.add(ReadOutcome.Stopped) }

    override fun close() { closeCalls.incrementAndGet() }
}

internal class RecordingSink : OwnerSink {
    val events = CopyOnWriteArrayList<String>()

    override fun onChunk(generation: Long, bytes: ByteArray) {
        events.add("chunk:$generation:" + bytes.joinToString(","))
    }

    override fun onClosed(generation: Long, cause: ClosureCause, detail: String?) {
        events.add("closed:$generation:${cause.code}:$detail")
    }
}
