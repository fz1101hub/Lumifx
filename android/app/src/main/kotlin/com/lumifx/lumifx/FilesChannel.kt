package com.lumifx.lumifx

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.provider.DocumentsContract
import android.provider.OpenableColumns
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.io.OutputStream
import kotlin.concurrent.thread

/**
 * `com.lumifx/files`: files the user keeps where they like, through the
 * system's document picker (no storage permission). `save` copies `path` to
 * the place chosen; `open` copies the file chosen to `path`; both answer
 * false when the user goes back. `share` hands a text to another app.
 */
class FilesChannel(
    private val activity: Activity,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler {

    private val channel = MethodChannel(messenger, "com.lumifx/files").also {
        it.setMethodCallHandler(this)
    }

    /** The call waiting for the picker, and the file on this side of it. */
    private var pending: MethodChannel.Result? = null
    private var file: File? = null

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "save", "open" -> {
                val path = call.argument<String>("path")
                if (path == null) {
                    result.error("path", "No path", null)
                    return
                }
                val saving = call.method == "save"
                val intent = Intent(
                    if (saving) Intent.ACTION_CREATE_DOCUMENT
                    else Intent.ACTION_OPEN_DOCUMENT
                ).addCategory(Intent.CATEGORY_OPENABLE)
                    .setType(if (saving) "application/octet-stream" else "*/*")
                if (saving) {
                    intent.putExtra(Intent.EXTRA_TITLE, File(path).name)
                }
                pending?.success(false)
                pending = result
                file = File(path)
                start(intent, if (saving) SAVE else OPEN)
            }
            "share" -> {
                val send = Intent(Intent.ACTION_SEND)
                    .setType("text/plain")
                    .putExtra(Intent.EXTRA_TEXT, call.argument<String>("text"))
                try {
                    activity.startActivity(Intent.createChooser(send, null))
                    result.success(true)
                } catch (e: ActivityNotFoundException) {
                    result.success(false)
                }
            }
            else -> result.notImplemented()
        }
    }

    private fun start(intent: Intent, request: Int) {
        try {
            @Suppress("DEPRECATION")
            activity.startActivityForResult(intent, request)
        } catch (e: ActivityNotFoundException) {
            pending?.error("picker", "No file picker on this phone", null)
            pending = null
        }
    }

    /** The picker's answer; false for any other request. */
    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != SAVE && requestCode != OPEN) {
            return false
        }
        val result = pending
        val local = file
        pending = null
        file = null
        val chosen = data?.data
        if (result == null || local == null) {
            return true
        }
        if (resultCode != Activity.RESULT_OK || chosen == null) {
            result.success(false)
            return true
        }
        // A cloud drive may take its time.
        thread {
            val problem = try {
                if (requestCode == SAVE) copyOut(local, chosen) else copyIn(chosen, local)
                null
            } catch (e: Exception) {
                e.message ?: e.javaClass.simpleName
            }
            activity.runOnUiThread {
                if (problem == null) result.success(true)
                else result.error("copy", problem, null)
            }
        }
        return true
    }

    private fun copyOut(from: File, to: Uri) {
        // Made by the picker just now, or a file of the user's to replace.
        val made = sizeOf(to) == 0L
        try {
            openToReplace(to).use { stream -> from.inputStream().use { it.copyTo(stream) } }
        } catch (e: Exception) {
            // No half backup left where the user looks for a whole one.
            if (made) {
                try {
                    DocumentsContract.deleteDocument(activity.contentResolver, to)
                } catch (ignored: Exception) {
                    // It cannot be deleted there.
                }
            }
            throw e
        }
    }

    /** Empties what is there: "w" alone may leave the end of a longer file. */
    private fun openToReplace(to: Uri): OutputStream {
        val resolver = activity.contentResolver
        val out = try {
            resolver.openOutputStream(to, "wt")
        } catch (e: Exception) {
            // Not every cloud drive knows that way.
            resolver.openOutputStream(to, "w")
        }
        return out ?: throw IOException("Cannot write there")
    }

    private fun sizeOf(document: Uri): Long? = try {
        activity.contentResolver.query(
            document, arrayOf(OpenableColumns.SIZE), null, null, null
        )?.use { if (it.moveToFirst() && !it.isNull(0)) it.getLong(0) else null }
    } catch (e: Exception) {
        null
    }

    private fun copyIn(from: Uri, to: File) {
        val source = activity.contentResolver.openInputStream(from)
            ?: throw IOException("Cannot read it")
        source.use { stream ->
            to.outputStream().use { out ->
                val buffer = ByteArray(64 * 1024)
                var total = 0L
                while (true) {
                    val read = stream.read(buffer)
                    if (read < 0) break
                    total += read
                    if (total > MAX_BYTES) throw IOException("Too large")
                    out.write(buffer, 0, read)
                }
            }
        }
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        pending?.success(false)
        pending = null
    }

    companion object {
        private const val SAVE = 4211
        private const val OPEN = 4212
        private const val MAX_BYTES = 1024L * 1024 * 1024
    }
}
