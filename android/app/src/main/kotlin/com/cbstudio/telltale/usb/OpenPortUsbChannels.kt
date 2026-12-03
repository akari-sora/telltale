package com.cbstudio.telltale.usb

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.StandardMethodCodec
import io.flutter.plugin.common.MethodChannel
import java.security.SecureRandom
import java.util.WeakHashMap
import java.util.concurrent.Executor

/**
 * Wires the two OpenPort USB channels onto a Flutter engine. Part of the
 * Android shell: this whole file is outside the JVM unit tests.
 *
 * `ApplicationPlatformChannels.register` runs again every time an Activity
 * attaches to an engine, including the engine the car service created. This
 * is the first stateful channel registered there, so registration is
 * idempotent per engine: a second call must not swap in a fresh endpoint and
 * orphan an open pipe. The USB state itself is one per process, which is
 * what stops a second engine from opening the same cable.
 */
internal object OpenPortUsbChannels {
    private const val METHOD_CHANNEL = "com.cbstudio.telltale/openport_usb"
    private const val EVENT_CHANNEL = "com.cbstudio.telltale/openport_usb/events"

    private val endpoints = WeakHashMap<FlutterEngine, OpenPortUsbEndpoint>()
    private var process: OpenPortUsbProcess? = null

    @Synchronized
    fun register(flutterEngine: FlutterEngine, context: Context) {
        if (endpoints.containsKey(flutterEngine)) return
        val endpoint = OpenPortUsbEndpoint(process(context))
        endpoints[flutterEngine] = endpoint
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(messenger, METHOD_CHANNEL).setMethodCallHandler { call, channelResult ->
            endpoint.onMethod(
                call.method,
                call.arguments,
                object : ChannelReply {
                    override fun success(result: Map<String, Any?>) = channelResult.success(result)

                    override fun error(code: String, message: String) = channelResult.error(code, message, null)

                    override fun notImplemented() = channelResult.notImplemented()
                },
            )
        }
        // EventChannel drops its current sink before passing cancel arguments to the
        // handler. Decode the same wire protocol here so a stale cancel has no effect.
        MethodChannel(messenger, EVENT_CHANNEL).setMethodCallHandler { call, result ->
            val token = call.arguments as? String
            if (token == null || token.isEmpty() || token.length > 64) {
                result.error("bad_arguments", "subscription", null)
            } else {
                when (call.method) {
                    "listen" -> {
                        endpoint.onListen(token) { event ->
                            messenger.send(EVENT_CHANNEL, StandardMethodCodec.INSTANCE.encodeSuccessEnvelope(event))
                        }
                        result.success(null)
                    }
                    "cancel" -> {
                        endpoint.onCancel(token)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        }
        flutterEngine.addEngineLifecycleListener(
            object : FlutterEngine.EngineLifecycleListener {
                // A hot restart discards the Dart side that owned the pipe.
                override fun onPreEngineRestart() = endpoint.onEngineGone("engine_restart")

                override fun onEngineWillDestroy() {
                    endpoint.onEngineGone("engine_destroyed")
                    forget(flutterEngine)
                }
            },
        )
    }

    @Synchronized
    private fun forget(flutterEngine: FlutterEngine) {
        endpoints.remove(flutterEngine)
    }

    private fun process(context: Context): OpenPortUsbProcess = process ?: run {
        val handler = Handler(Looper.getMainLooper())
        val random = SecureRandom()
        val release = Executor { Thread(it, "openport-usb-release").start() }
        OpenPortUsbProcess(
            host = AndroidUsbHost(context, release),
            clock = { SystemClock.elapsedRealtime() },
            main = Executor { handler.post(it) },
            // Opening and releasing are short-lived and rare; a thread each
            // keeps them off the main thread without a pool to shut down.
            io = Executor { Thread(it, "openport-usb-open").start() },
            release = release,
            scheduler = { delayMs, task ->
                val runnable = Runnable { task() }
                handler.postDelayed(runnable, delayMs)
                val cancel: () -> Unit = { handler.removeCallbacks(runnable) }
                cancel
            },
            newToken = {
                val bytes = ByteArray(16)
                random.nextBytes(bytes)
                bytes.joinToString("") { "%02x".format(it) }
            },
        ).also { process = it }
    }
}
