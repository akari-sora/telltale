package com.cbstudio.telltale

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.ContentResolver
import android.content.Intent
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.provider.DocumentsContract
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry
import java.io.Closeable
import java.io.FileNotFoundException
import java.io.IOException
import java.io.InputStream
import java.io.OutputStream
import java.security.MessageDigest
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * The stream steps of an ECU Studio "save a copy", free of Android types so
 * the JVM unit tests run them as they run on a phone.
 */
internal object DocumentCopyIo {
    enum class Write { WRITTEN, NO_STREAM }

    /** What a document holds: its length, SHA-256 and whether it is longer than asked. */
    data class Digest(val length: Long, val sha256: String, val longer: Boolean)

    /**
     * The streams the channel has open, so that an engine going away for good
     * can close them: a provider read or write blocked on one then fails
     * instead of running on for an engine nobody listens to. After
     * [closeAll], a stream handed to [track] is closed at once and refused.
     */
    class OpenStreams {
        private val open = LinkedHashSet<Closeable>()
        private var closed = false

        fun <T : Closeable> track(stream: T): T {
            synchronized(this) {
                if (!closed) {
                    open.add(stream)
                    return stream
                }
            }
            stream.close()
            throw IOException("detached")
        }

        fun release(stream: Closeable) {
            synchronized(this) { open.remove(stream) }
        }

        fun closeAll() {
            val all = synchronized(this) {
                closed = true
                open.toList().also { open.clear() }
            }
            for (stream in all) {
                try {
                    stream.close()
                } catch (ignored: IOException) {
                    // Closing is all that is left to do; the read or write
                    // on it fails either way.
                }
            }
        }
    }

    /**
     * Starts the create-document screen. Any exception is returned, not only
     * the missing-screen one: whatever the launch threw, no answer will come
     * back for it, so the caller must stop waiting for one.
     */
    fun tryLaunch(start: () -> Unit): Exception? =
        try {
            start()
            null
        } catch (failure: Exception) {
            failure
        }

    /**
     * Writes [bytes] as the whole content behind [open]. A provider may give
     * no stream at all (`ContentResolver.openOutputStream` returns null):
     * that is [Write.NO_STREAM], never a copy written. Errors of the write and
     * of the close propagate, because a provider may store the bytes only when
     * the stream closes.
     */
    fun write(open: () -> OutputStream?, bytes: ByteArray, streams: OpenStreams? = null): Write {
        val opened = open() ?: return Write.NO_STREAM
        val stream = streams?.track(opened) ?: opened
        try {
            stream.use {
                it.write(bytes)
                it.flush()
            }
        } finally {
            streams?.release(stream)
        }
        return Write.WRITTEN
    }

    /**
     * Length and SHA-256 of what [open] reads, stopping after [maxBytes]: a
     * document holding more is reported as [Digest.longer] without reading the
     * rest, so a [maxBytes] of 0 only asks whether the document holds
     * anything. Null when the provider gives no stream to read.
     */
    fun digest(open: () -> InputStream?, maxBytes: Long, streams: OpenStreams? = null): Digest? {
        val opened = open() ?: return null
        val stream = streams?.track(opened) ?: opened
        val sha = MessageDigest.getInstance("SHA-256")
        var length = 0L
        var longer = false
        try {
            stream.use { input ->
                val buffer = ByteArray(64 * 1024)
                while (true) {
                    val read = input.read(buffer)
                    if (read < 0) break
                    if (read > maxBytes - length) {
                        longer = true
                        break
                    }
                    sha.update(buffer, 0, read)
                    length += read
                }
            }
        } finally {
            streams?.release(stream)
        }
        val hex = sha.digest().joinToString("") { "%02x".format(it.toInt() and 0xFF) }
        return Digest(length, hex, longer)
    }
}

/**
 * Lets ECU Studio save a copy through the Storage Access Framework and prove
 * what the chosen document holds afterwards.
 *
 * android_file_picker 1.0.1 cannot do this: it writes nothing when the
 * provider gives no output stream and still answers with the document
 * (`FileUtils.writeBytesData`), and it answers with the path part of the
 * document's URI only (`FilePickerDelegate.saveFile`, `renamedUri.path`), so
 * the document can be neither checked nor removed afterwards. Here the
 * create-document screen answers with the full URI, and Dart writes, reads
 * back and, when the bytes are not all there, removes the document through
 * the methods below.
 *
 * Methods: `create` (fileName, mimeType) answers the new document's URI, null
 * when the operator closed the screen, or the error `no_document` when the
 * screen came back without one (`no_document_ui` or `launch_failed` when it
 * could not be shown); `write` (uri, bytes) answers `written` or `refused`
 * (no stream or no permission); `digest` (uri, maxBytes) answers length,
 * sha256 and longer; `delete` (uri) answers whether the provider removed it.
 * No answer carries a path or an exception text.
 *
 * The screen can also hand back a document that already exists (the
 * operator taps one and confirms replacing it), so Dart asks `digest` with
 * maxBytes 0 first and writes only into a document that holds nothing.
 *
 * When the engine goes away for good, the streams still open are closed and
 * the queued work is dropped; no answer is sent after that.
 */
class DocumentCopyChannel :
    FlutterPlugin,
    ActivityAware,
    MethodChannel.MethodCallHandler,
    PluginRegistry.ActivityResultListener {
    private var channel: MethodChannel? = null
    private var resolver: ContentResolver? = null
    private var binding: ActivityPluginBinding? = null
    private var pendingCreate: MethodChannel.Result? = null
    private var io: ExecutorService? = null
    private var streams = DocumentCopyIo.OpenStreams()

    @Volatile
    private var attached = false
    private val main = Handler(Looper.getMainLooper())

    override fun onAttachedToEngine(flutter: FlutterPlugin.FlutterPluginBinding) {
        resolver = flutter.applicationContext.contentResolver
        io = Executors.newSingleThreadExecutor()
        streams = DocumentCopyIo.OpenStreams()
        attached = true
        channel = MethodChannel(flutter.binaryMessenger, CHANNEL).also {
            it.setMethodCallHandler(this)
        }
    }

    override fun onDetachedFromEngine(flutter: FlutterPlugin.FlutterPluginBinding) {
        attached = false
        channel?.setMethodCallHandler(null)
        channel = null
        // Nobody will read an answer any more: a blocked provider read or
        // write is cut off by closing its stream, and queued work is dropped.
        streams.closeAll()
        io?.shutdownNow()
        io = null
        resolver = null
        pendingCreate = null
    }

    override fun onAttachedToActivity(activity: ActivityPluginBinding) {
        binding = activity
        activity.addActivityResultListener(this)
    }

    override fun onDetachedFromActivityForConfigChanges() {
        // The screen's answer comes to the recreated activity; keep waiting.
        binding?.removeActivityResultListener(this)
        binding = null
    }

    override fun onReattachedToActivityForConfigChanges(activity: ActivityPluginBinding) {
        onAttachedToActivity(activity)
    }

    override fun onDetachedFromActivity() {
        binding?.removeActivityResultListener(this)
        binding = null
        // No activity will receive the screen's answer any more.
        pendingCreate?.error("activity_gone", null, null)
        pendingCreate = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "create" -> create(call, result)
            "write" -> {
                val uri = uriOf(call, result) ?: return
                val bytes = call.argument<ByteArray>("bytes")
                if (bytes == null) {
                    result.error("bad_arguments", null, null)
                    return
                }
                onIo(result) { open ->
                    val outcome = try {
                        DocumentCopyIo.write({ resolver?.openOutputStream(uri, "w") }, bytes, open)
                    } catch (refused: FileNotFoundException) {
                        DocumentCopyIo.Write.NO_STREAM
                    } catch (refused: SecurityException) {
                        DocumentCopyIo.Write.NO_STREAM
                    }
                    if (outcome == DocumentCopyIo.Write.WRITTEN) "written" else "refused"
                }
            }
            "digest" -> {
                val uri = uriOf(call, result) ?: return
                val maxBytes = call.argument<Number>("maxBytes")?.toLong()
                if (maxBytes == null || maxBytes < 0) {
                    result.error("bad_arguments", null, null)
                    return
                }
                onIo(result) { open ->
                    val digest = DocumentCopyIo.digest({ resolver?.openInputStream(uri) }, maxBytes, open)
                        ?: throw FileNotFoundException("no stream")
                    mapOf(
                        "length" to digest.length,
                        "sha256" to digest.sha256,
                        "longer" to digest.longer,
                    )
                }
            }
            "delete" -> {
                val uri = uriOf(call, result) ?: return
                onIo(result) { _ ->
                    val content = resolver ?: return@onIo false
                    try {
                        DocumentsContract.deleteDocument(content, uri)
                    } catch (refused: Exception) {
                        false
                    }
                }
            }
            else -> result.notImplemented()
        }
    }

    private fun create(call: MethodCall, result: MethodChannel.Result) {
        val activity = binding?.activity
        val fileName = call.argument<String>("fileName")
        val mimeType = call.argument<String>("mimeType")
        when {
            fileName.isNullOrEmpty() || mimeType.isNullOrEmpty() ->
                result.error("bad_arguments", null, null)
            activity == null -> result.error("no_activity", null, null)
            pendingCreate != null -> result.error("already_active", null, null)
            else -> {
                val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                    addCategory(Intent.CATEGORY_OPENABLE)
                    type = mimeType
                    putExtra(Intent.EXTRA_TITLE, fileName)
                }
                pendingCreate = result
                val failure = DocumentCopyIo.tryLaunch {
                    activity.startActivityForResult(intent, REQUEST_CODE)
                }
                if (failure != null) {
                    // No answer comes for a screen that never started, so the
                    // next copy must not find this one still waiting.
                    pendingCreate = null
                    val code = if (failure is ActivityNotFoundException) "no_document_ui" else "launch_failed"
                    result.error(code, null, null)
                }
            }
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != REQUEST_CODE) return false
        val result = pendingCreate ?: return true
        pendingCreate = null
        val uri = data?.data
        when {
            resultCode == Activity.RESULT_OK && uri != null -> result.success(uri.toString())
            resultCode == Activity.RESULT_CANCELED -> result.success(null)
            // Back without a document: nothing was created to remove.
            else -> result.error("no_document", null, null)
        }
        return true
    }

    private fun uriOf(call: MethodCall, result: MethodChannel.Result): Uri? {
        val text = call.argument<String>("uri")
        val uri = text?.let(Uri::parse)
        if (uri == null || uri.scheme != ContentResolver.SCHEME_CONTENT) {
            result.error("bad_arguments", null, null)
            return null
        }
        return uri
    }

    /**
     * Runs [work] off the main thread and answers on it, unless the engine
     * went away meanwhile. [work] opens its streams through the tracker it is
     * handed, so a detach can close them.
     */
    private fun onIo(result: MethodChannel.Result, work: (DocumentCopyIo.OpenStreams) -> Any?) {
        val executor = io
        if (executor == null) {
            result.error("detached", null, null)
            return
        }
        val open = streams
        try {
            executor.execute {
                try {
                    val answer = work(open)
                    main.post { if (attached) result.success(answer) }
                } catch (failure: Exception) {
                    // The class name only: an exception text can carry a path.
                    main.post { if (attached) result.error("io_failed", failure.javaClass.simpleName, null) }
                }
            }
        } catch (rejected: java.util.concurrent.RejectedExecutionException) {
            result.error("detached", null, null)
        }
    }

    private companion object {
        const val CHANNEL = "com.cbstudio.telltale/document_copy"

        /** Unlike android_file_picker's 0x4F50 and 0x4F51. */
        const val REQUEST_CODE = 0x7C0D
    }
}
