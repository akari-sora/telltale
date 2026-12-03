package com.cbstudio.telltale.usb

import org.junit.Assert.*
import org.junit.Test
import java.util.concurrent.CopyOnWriteArrayList
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

class UsbReadRequestsTest {
    private val events = CopyOnWriteArrayList<String>()
    private val pool = UsbReadRequests<Int>({ events.add("cancel $it") }, { events.add("close $it") })
    private val clock = FakeClock(10)

    private fun post(id: Int) = pool.post({ id }, { true }, { events.add("post $it"); true })

    @Test
    fun `stop includes a post already in progress and excludes every later post`() {
        val entered = CountDownLatch(1)
        val finish = CountDownLatch(1)
        val stopping = CountDownLatch(1)
        val poster = Thread {
            pool.post({ 1 }, {
                entered.countDown()
                check(finish.await(5, TimeUnit.SECONDS))
                true
            }, { events.add("post $it"); true })
        }
        poster.start()
        assertTrue(entered.await(5, TimeUnit.SECONDS))
        val closer = Thread { stopping.countDown(); pool.stop() }
        closer.start()
        assertTrue(stopping.await(5, TimeUnit.SECONDS))
        finish.countDown()
        poster.join(5_000)
        closer.join(5_000)
        assertFalse(poster.isAlive || closer.isAlive)
        assertEquals("rx_stopped", post(2))
        assertFalse(pool.enqueue(1) { events.add("repost"); true })
        pool.release(clock, 50, { events.add("reap $it"); 1 }, { events.add("fd") })
        assertEquals(listOf("post 1", "cancel 1", "reap 50", "close 1", "fd"), events)
    }

    @Test
    fun `completed and unqueued handles are closed once without waiting on them`() {
        post(1)
        post(2)
        assertEquals("rx_request_init_failed", pool.post({ 3 }, { false }, { true }))
        assertEquals("rx_queue_failed", pool.post({ 4 }, { true }, { false }))
        assertTrue(pool.completed(2))
        assertFalse(pool.completed(9))
        pool.stop()
        pool.stop()
        pool.release(clock, 50, { events.add("reap $it"); 1 }, { events.add("fd") })
        assertEquals(listOf("post 1", "post 2", "cancel 1", "reap 50", "close 1",
            "close 2", "close 3", "close 4", "fd"), events)
    }

    @Test
    fun `a missing completion closes the fd before freeing handles within one total deadline`() {
        post(1)
        post(2)
        pool.release(clock, 50, {
            events.add("reap $it")
            if (it == 50L) { clock.now.addAndGet(35); 1 } else null
        }, { events.add("fd") })
        assertEquals(listOf("post 1", "post 2", "cancel 1", "cancel 2", "reap 50", "reap 15",
            "fd", "close 1", "close 2"), events)
    }
}
