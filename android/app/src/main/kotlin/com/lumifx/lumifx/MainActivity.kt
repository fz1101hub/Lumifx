package com.lumifx.lumifx

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject

class MainActivity : FlutterActivity() {
    private var phoneAudio: PhoneAudioCapture? = null
    private var background: BackgroundPlaybackChannel? = null
    private var nfc: NfcChannel? = null
    private var nearby: NearbyChannel? = null
    private var notificationLights: NotificationLightsChannel? = null
    private var calendar: CalendarChannel? = null
    private var homeAway: HomeAwayChannel? = null
    private var files: FilesChannel? = null
    private var nowPlaying: NowPlayingChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        Watch.attach(flutterEngine)
        phoneAudio = PhoneAudioCapture(this, flutterEngine.dartExecutor.binaryMessenger)
        background = BackgroundPlaybackChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        nfc = NfcChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        nearby = NearbyChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        notificationLights =
            NotificationLightsChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        calendar = CalendarChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        homeAway = HomeAwayChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        files = FilesChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        nowPlaying = NowPlayingChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        // The home-screen widgets' content: stored, then every widget redrawn.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.lumifx/widgets")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "update" -> {
                        val content = (call.arguments as? Map<*, *>)?.let { JSONObject(it) }
                        if (content != null) {
                            WidgetData.save(applicationContext, content)
                            FavoritesWidgetProvider.updateAll(applicationContext)
                            Watch.send(applicationContext, content)
                        }
                        result.success(null)
                    }
                    "updateCountdowns" -> {
                        val content = call.argument<String>("content")
                        if (content != null) {
                            CountdownData.save(
                                applicationContext, content,
                                call.argument<Map<*, *>>("pictures") ?: emptyMap<Any, Any>(),
                            )
                            CountdownWidgetProvider.updateAll(applicationContext)
                        }
                        result.success(null)
                    }
                    "canPin" -> result.success(CountdownWidgetProvider.canPin(applicationContext))
                    "pinCountdown" -> {
                        CountdownWidgetProvider.pin(applicationContext)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /**
     * Back on the first page puts the app away, as the home gesture does.
     * Flutter would end the activity, and with it what plays: the lights
     * would stay as the effect left them.
     */
    override fun popSystemNavigator(): Boolean = moveTaskToBack(true)

    override fun onStart() {
        super.onStart()
        Watch.onScreen(true)
    }

    override fun onStop() {
        Watch.onScreen(false)
        super.onStop()
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (phoneAudio?.onActivityResult(requestCode, resultCode, data) != true &&
            files?.onActivityResult(requestCode, resultCode, data) != true
        ) {
            super.onActivityResult(requestCode, resultCode, data)
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        if (calendar?.onRequestPermissionsResult(requestCode, grantResults) != true &&
            homeAway?.onRequestPermissionsResult(requestCode, grantResults) != true
        ) {
            super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        }
    }

    override fun onDestroy() {
        Watch.detach(flutterEngine)
        phoneAudio?.dispose()
        phoneAudio = null
        background?.dispose()
        background = null
        nfc?.dispose()
        nfc = null
        nearby?.dispose()
        nearby = null
        notificationLights?.dispose()
        notificationLights = null
        calendar?.dispose()
        calendar = null
        homeAway?.dispose()
        homeAway = null
        files?.dispose()
        files = null
        nowPlaying?.dispose()
        nowPlaying = null
        super.onDestroy()
    }
}
