package com.lumifx.lumifx

import android.content.Context
import android.os.Handler
import android.os.Looper
import com.google.android.gms.tasks.Task
import com.google.android.gms.tasks.TaskCompletionSource
import com.google.android.gms.tasks.Tasks
import com.google.android.gms.wearable.PutDataMapRequest
import com.google.android.gms.wearable.Wearable
import com.google.android.gms.wearable.WearableListenerService
import io.flutter.embedding.engine.FlutterEngine
import org.json.JSONObject

/**
 * The phone's side of the Wear OS app (wear/, docs/WATCH.md): the
 * favourites go to the watch, links come back from it.
 */
object Watch {
    private val main = Handler(Looper.getMainLooper())

    /** The app at work, if it is open at all. */
    private var engine: FlutterEngine? = null
    private var onScreen = false

    fun attach(engine: FlutterEngine) {
        this.engine = engine
    }

    fun detach(engine: FlutterEngine?) {
        if (this.engine === engine) {
            this.engine = null
        }
    }

    fun onScreen(visible: Boolean) {
        onScreen = visible
    }

    /** Kept for the watch by Google Play services, also when it is away. */
    fun send(context: Context, content: JSONObject) {
        try {
            val request = PutDataMapRequest.create("/favourites").apply {
                dataMap.putString("content", content.toString())
            }
            // Without a watch, or Google Play services, it fails by itself.
            Wearable.getDataClient(context)
                .putDataItem(request.asPutDataRequest().setUrgent())
        } catch (e: Exception) {
            // No Google Play services on this phone.
        }
    }

    /**
     * Hands [link] to the app like any other link, when it can move the
     * lights now: on the screen, or playing with the screen off. Asleep in
     * the background it would be frozen halfway.
     */
    fun open(link: String): Task<ByteArray> {
        val done = TaskCompletionSource<ByteArray>()
        main.post {
            val engine = this.engine
            val able = engine != null && (onScreen || PlaybackService.isRunning)
            if (able) {
                engine!!.navigationChannel.pushRouteInformation(link)
            }
            done.setResult(byteArrayOf(if (able) 1 else 0))
        }
        return done.task
    }
}

/** Woken by the watch. Only the same app, signed by us, can reach it. */
class WatchService : WearableListenerService() {
    override fun onRequest(nodeId: String, path: String, request: ByteArray): Task<ByteArray>? {
        val link = String(request)
        return if (path == "/open" && link.startsWith("lumifx://app/")) {
            Watch.open(link)
        } else {
            Tasks.forResult(byteArrayOf(0))
        }
    }
}
