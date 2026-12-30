package com.lumifx.lumifx

import android.app.Activity
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.media.MediaMetadata
import android.media.session.MediaController
import android.media.session.MediaSessionManager
import android.media.session.PlaybackState
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.provider.Settings
import android.service.notification.NotificationListenerService
import androidx.core.app.NotificationManagerCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

/**
 * What Android asks of an app that wants to know the song the phone plays.
 * It does nothing with the notifications it could see.
 */
class NowPlayingListener : NotificationListenerService()

/**
 * The song the phone plays, whichever app plays it, for the Dart
 * `ChannelNowPlaying`: title, artist, length, cover and the point reached,
 * as every music app tells Android for its lock screen. Android lets an
 * app read them only with notification access; no notification is looked
 * at here.
 *
 * Method channel `com.lumifx/now_playing`: `hasAccess` -> Boolean,
 * `requestAccess` opens the page of the settings where it is given.
 * Event channel `com.lumifx/now_playing/events`: a map at every change,
 * null when nothing plays. Nothing is read while no one listens.
 */
class NowPlayingChannel(
    private val activity: Activity,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler, EventChannel.StreamHandler,
    MediaSessionManager.OnActiveSessionsChangedListener {

    private val methods = MethodChannel(messenger, CHANNEL).also { it.setMethodCallHandler(this) }
    private val events = EventChannel(messenger, "$CHANNEL/events").also { it.setStreamHandler(this) }
    private val main = Handler(Looper.getMainLooper())
    private val context: Context = activity.applicationContext
    private val listener = ComponentName(context, NowPlayingListener::class.java)
    private val sessions = context.getSystemService(MediaSessionManager::class.java)

    private var sink: EventChannel.EventSink? = null
    private var controllers: List<MediaController> = emptyList()
    private var current: MediaController? = null
    private var coverOf: String? = null

    private val callback = object : MediaController.Callback() {
        override fun onPlaybackStateChanged(state: PlaybackState?) = tell()
        override fun onMetadataChanged(metadata: MediaMetadata?) {
            // Some apps change the title first and the cover after it.
            coverOf = null
            tell()
        }

        override fun onSessionDestroyed() = refresh()
    }

    /** Now and then even if nothing changed: the clocks drift. */
    private val again = object : Runnable {
        override fun run() {
            tell()
            main.postDelayed(this, AGAIN_MS)
        }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "hasAccess" -> result.success(hasAccess())
            "requestAccess" -> {
                openAccessSettings()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    /** Where Android gives an app notification access: ours at once, if it can. */
    private fun openAccessSettings() {
        val all = Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
        val ours = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            Intent(Settings.ACTION_NOTIFICATION_LISTENER_DETAIL_SETTINGS).putExtra(
                Settings.EXTRA_NOTIFICATION_LISTENER_COMPONENT_NAME,
                listener.flattenToString(),
            )
        } else {
            all
        }
        try {
            activity.startActivity(ours)
        } catch (e: Exception) {
            activity.startActivity(all)
        }
    }

    private fun hasAccess() = NotificationManagerCompat.getEnabledListenerPackages(context)
        .contains(context.packageName)

    // --- EventChannel.StreamHandler ---

    override fun onListen(arguments: Any?, eventSink: EventChannel.EventSink?) {
        sink = eventSink
        coverOf = null
        try {
            sessions.addOnActiveSessionsChangedListener(this, listener, main)
            refresh()
            main.removeCallbacks(again)
            main.postDelayed(again, AGAIN_MS)
        } catch (e: SecurityException) {
            eventSink?.error("no_access", e.message, null)
        }
    }

    override fun onCancel(arguments: Any?) = stop()

    override fun onActiveSessionsChanged(active: MutableList<MediaController>?) = follow(active.orEmpty())

    private fun refresh() {
        val active = try {
            sessions.getActiveSessions(listener)
        } catch (e: SecurityException) {
            // Taken away in the settings meanwhile.
            emptyList()
        }
        follow(active)
    }

    private fun follow(active: List<MediaController>) {
        controllers.forEach { it.unregisterCallback(callback) }
        controllers = active.filter { it.packageName != context.packageName }
        controllers.forEach { it.registerCallback(callback, main) }
        tell()
    }

    /** The one that plays; else the one that did, paused. */
    private fun choose(): MediaController? {
        controllers.firstOrNull { it.playbackState?.state == PlaybackState.STATE_PLAYING }
            ?.let { return it }
        return controllers.firstOrNull { it.sessionToken == current?.sessionToken }
            ?: controllers.firstOrNull { it.metadata != null }
    }

    private fun tell() {
        val sink = sink ?: return
        val controller = choose()
        current = controller
        val metadata = controller?.metadata
        val title = metadata?.text(MediaMetadata.METADATA_KEY_TITLE, MediaMetadata.METADATA_KEY_DISPLAY_TITLE)
        if (metadata == null || title == null) {
            sink.success(null)
            return
        }
        val artist = metadata.text(
            MediaMetadata.METADATA_KEY_ARTIST,
            MediaMetadata.METADATA_KEY_ALBUM_ARTIST,
            MediaMetadata.METADATA_KEY_AUTHOR,
            MediaMetadata.METADATA_KEY_DISPLAY_SUBTITLE,
        )
        val state = controller.playbackState
        val playing = state?.state == PlaybackState.STATE_PLAYING
        val speed = state?.playbackSpeed?.takeIf { it > 0 } ?: 1f
        var position = state?.position?.coerceAtLeast(0) ?: 0
        if (playing && state != null && state.lastPositionUpdateTime > 0) {
            position += ((SystemClock.elapsedRealtime() - state.lastPositionUpdateTime) * speed).toLong()
        }
        val event = hashMapOf<String, Any?>(
            "title" to title,
            "artist" to artist,
            "album" to metadata.text(MediaMetadata.METADATA_KEY_ALBUM),
            "durationMs" to metadata.getLong(MediaMetadata.METADATA_KEY_DURATION),
            "positionMs" to position,
            "playing" to playing,
            "speed" to speed.toDouble(),
        )
        // Once for each song: some apps give the cover a moment later.
        val song = "$title\n$artist"
        if (song != coverOf) {
            cover(metadata)?.let {
                event["cover"] = it
                coverOf = song
            }
        }
        sink.success(event)
    }

    private fun MediaMetadata.text(vararg keys: String): String? =
        keys.firstNotNullOfOrNull { key -> getText(key)?.toString()?.takeIf { it.isNotBlank() } }

    /** Small: only its colours are wanted. */
    private fun cover(metadata: MediaMetadata): ByteArray? = try {
        val picture = metadata.getBitmap(MediaMetadata.METADATA_KEY_ALBUM_ART)
            ?: metadata.getBitmap(MediaMetadata.METADATA_KEY_ART)
            ?: metadata.getBitmap(MediaMetadata.METADATA_KEY_DISPLAY_ICON)
        picture?.let {
            val readable = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                it.config == Bitmap.Config.HARDWARE
            ) {
                it.copy(Bitmap.Config.ARGB_8888, false)
            } else {
                it
            }
            val small = Bitmap.createScaledBitmap(readable, COVER_SIZE, COVER_SIZE, true)
            ByteArrayOutputStream().use { out ->
                small.compress(Bitmap.CompressFormat.PNG, 100, out)
                out.toByteArray()
            }
        }
    } catch (e: Exception) {
        // A picture freed by its app: the song has colours of its own.
        null
    }

    private fun stop() {
        sink = null
        main.removeCallbacks(again)
        sessions.removeOnActiveSessionsChangedListener(this)
        controllers.forEach { it.unregisterCallback(callback) }
        controllers = emptyList()
        current = null
    }

    fun dispose() {
        stop()
        methods.setMethodCallHandler(null)
        events.setStreamHandler(null)
    }

    companion object {
        const val CHANNEL = "com.lumifx/now_playing"
        private const val AGAIN_MS = 10_000L
        private const val COVER_SIZE = 96
    }
}
