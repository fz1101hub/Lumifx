package com.lumifx.lumifx

import android.Manifest
import android.annotation.SuppressLint
import android.app.Activity
import android.app.PendingIntent
import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject
import java.net.URL
import java.security.KeyStore
import java.util.concurrent.Executors
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec
import javax.net.ssl.HostnameVerifier
import javax.net.ssl.HttpsURLConnection
import javax.net.ssl.SSLContext

/**
 * Leaving and coming home with the app closed: a proximity alert around
 * home, and on crossing it this phone tells the bridge itself (its own
 * presence sensor; the last one out switches every light off; after dark
 * the hall lights up). The same as `leftHome`/`cameHome` in Dart.
 *
 * The bridge only listens on the home Wi-Fi, which the phone may not have
 * joined yet: coming home is told again when it has. Leaving is only
 * tried for a few minutes, or the lights would go off on coming back.
 */
object HomeAway {
    private const val PREFS = "home_away"
    private const val CONFIG = "config"
    private const val ALIAS = "lumifx_home_away"
    private const val ACTION = "com.lumifx.lumifx.HOME_AWAY"

    /** Whether the phone was last seen in the circle. */
    private const val HOME = "home"

    /** A crossing (true: in) the bridge has not heard of, and when. */
    private const val UNTOLD = "untold"
    private const val CROSSED_AT = "crossed_at"
    private const val JOB = 4211
    private const val LEAVING_MS = 5 * 60_000L
    private const val HALL_MS = 15 * 60_000L

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    @Synchronized
    fun save(context: Context, json: String?) {
        val prefs = prefs(context)
        if (json == null) {
            prefs.edit().clear().apply()
            jobs(context).cancel(JOB)
            return
        }
        if (load(context)?.optString("sensor") != JSONObject(json).optString("sensor")) {
            // A new home, set from inside it.
            prefs.edit().putBoolean(HOME, true).remove(UNTOLD).apply()
        }
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE, key())
        val sealed = cipher.iv + cipher.doFinal(json.toByteArray(Charsets.UTF_8))
        prefs.edit().putString(CONFIG, Base64.encodeToString(sealed, Base64.NO_WRAP)).apply()
    }

    fun load(context: Context): JSONObject? {
        val stored = prefs(context)
            .getString(CONFIG, null) ?: return null
        return try {
            val sealed = Base64.decode(stored, Base64.NO_WRAP)
            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
            cipher.init(Cipher.DECRYPT_MODE, key(), GCMParameterSpec(128, sealed, 0, 12))
            JSONObject(String(cipher.doFinal(sealed, 12, sealed.size - 12), Charsets.UTF_8))
        } catch (e: Exception) {
            // A key lost with a restore: the app sends it again.
            null
        }
    }

    private fun key(): SecretKey {
        val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        (store.getKey(ALIAS, null) as? SecretKey)?.let { return it }
        val generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
        generator.init(
            KeyGenParameterSpec.Builder(
                ALIAS,
                KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT,
            )
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .build(),
        )
        return generator.generateKey()
    }

    private fun pending(context: Context): PendingIntent {
        val intent = Intent(context, HomeAwayReceiver::class.java).setAction(ACTION)
        // Mutable: the system adds whether the phone is entering.
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or
            (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) PendingIntent.FLAG_MUTABLE else 0)
        return PendingIntent.getBroadcast(context, 4208, intent, flags)
    }

    fun hasLocation(context: Context) =
        context.checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) ==
            PackageManager.PERMISSION_GRANTED

    /** Watches the circle around home, or stops without settings. */
    @SuppressLint("MissingPermission")
    fun register(context: Context) {
        val manager = context.getSystemService(Context.LOCATION_SERVICE) as LocationManager
        val config = load(context)
        try {
            manager.removeProximityAlert(pending(context))
            if (config != null && hasLocation(context)) {
                manager.addProximityAlert(
                    config.getDouble("latitude"),
                    config.getDouble("longitude"),
                    config.getInt("radius").toFloat(),
                    -1,
                    pending(context),
                )
            }
        } catch (e: SecurityException) {
            // Location taken back: nothing to watch.
        }
    }

    private fun jobs(context: Context) =
        context.getSystemService(Context.JOB_SCHEDULER_SERVICE) as JobScheduler

    /** The system says the phone is now in or out of the circle. */
    fun crossed(context: Context, entering: Boolean) {
        synchronized(this) {
            val prefs = prefs(context)
            if (entering && prefs.getBoolean(HOME, true)) {
                // Not a homecoming: a proximity alert set again (the app
                // opened, the phone restarted) starts by saying "in".
                return
            }
            prefs.edit()
                .putBoolean(HOME, entering)
                .putBoolean(UNTOLD, entering)
                .putLong(CROSSED_AT, System.currentTimeMillis())
                .commit()
        }
        if (!tell(context)) {
            jobs(context).schedule(
                JobInfo.Builder(JOB, ComponentName(context, HomeAwayJob::class.java))
                    .setRequiredNetworkType(JobInfo.NETWORK_TYPE_UNMETERED)
                    .setBackoffCriteria(30_000, JobInfo.BACKOFF_POLICY_LINEAR)
                    .setPersisted(true)
                    .build(),
            )
        }
    }

    /** Tells the bridge the last crossing; false: to be tried again. */
    @Synchronized
    fun tell(context: Context): Boolean {
        val prefs = prefs(context)
        if (!prefs.contains(UNTOLD)) return true
        val entering = prefs.getBoolean(UNTOLD, true)
        val ago = System.currentTimeMillis() - prefs.getLong(CROSSED_AT, 0)
        val tooLate = !entering && ago > LEAVING_MS
        if (!tooLate && !cross(context, entering, hall = ago < HALL_MS)) return false
        prefs.edit().remove(UNTOLD).apply()
        return true
    }

    /** False when the bridge did not answer. */
    private fun cross(context: Context, entering: Boolean, hall: Boolean): Boolean {
        val config = load(context) ?: return true
        val host = config.getString("host")
        val key = config.getString("key")
        val sensor = config.getString("sensor")
        val ssl = BridgeSignal.pinnedContext(
            config.getString("fingerprint").lowercase(),
            config.optString("bridgeId").lowercase(),
        )
        fun call(method: String, path: String, body: String? = null) =
            request(ssl, host, method, "/api/$key$path", body)
        call("PUT", "/sensors/$sensor/state", """{"presence":$entering}""") ?: return false
        val sensors = call("GET", "/sensors")?.let {
            try { JSONObject(it) } catch (e: Exception) { null }
        } ?: return false
        if (!entering) {
            if (!config.optBoolean("offOnLeave", true)) return true
            val someoneHome = sensors.keys().asSequence().any { id ->
                val value = sensors.optJSONObject(id) ?: return@any false
                val counts = value.optString("type") == "Geofence" ||
                    (value.optString("type") == "CLIPPresence" &&
                        value.optString("modelid") == "LumiFXPresence")
                id != sensor && counts &&
                    value.optJSONObject("state")?.optBoolean("presence") == true
            }
            if (someoneHome) return true
            return call("PUT", "/groups/0/action", """{"on":false,"transitiontime":20}""") != null
        } else {
            val group = if (config.isNull("hallGroup")) "" else config.optString("hallGroup")
            if (group.isEmpty() || !hall) return true
            val dark = sensors.keys().asSequence().any { id ->
                val value = sensors.optJSONObject(id)
                value?.optString("type") == "Daylight" &&
                    value.optJSONObject("state")?.let {
                        it.has("daylight") && !it.isNull("daylight") && !it.getBoolean("daylight")
                    } == true
            }
            if (!dark) return true
            return call("PUT", "/groups/$group/action", """{"on":true,"bri":180,"ct":366}""") != null
        }
    }

    private fun request(
        context: SSLContext,
        host: String,
        method: String,
        path: String,
        body: String?,
    ): String? {
        var connection: HttpsURLConnection? = null
        return try {
            connection = (URL("https", host, 443, path).openConnection() as HttpsURLConnection).apply {
                sslSocketFactory = context.socketFactory
                hostnameVerifier = HostnameVerifier { name, _ -> name.equals(host, ignoreCase = true) }
                instanceFollowRedirects = false
                connectTimeout = 5000
                readTimeout = 5000
                requestMethod = method
                if (body != null) {
                    doOutput = true
                    setRequestProperty("Content-Type", "application/json")
                }
            }
            if (body != null) {
                connection.outputStream.use { it.write(body.toByteArray(Charsets.UTF_8)) }
            }
            if (connection.responseCode !in 200..299) return null
            connection.inputStream.bufferedReader().use { it.readText() }
        } catch (e: Exception) {
            null
        } finally {
            connection?.disconnect()
        }
    }

    /**
     * Where the phone is now: a position minutes old may be the office.
     * Null when it cannot tell within half a minute.
     */
    @SuppressLint("MissingPermission")
    fun currentLocation(context: Context, answer: (Location?) -> Unit) {
        if (!hasLocation(context)) return answer(null)
        val manager = context.getSystemService(Context.LOCATION_SERVICE) as LocationManager
        try {
            val providers = manager.getProviders(true)
            providers.mapNotNull { manager.getLastKnownLocation(it) }
                .filter { System.currentTimeMillis() - it.time < FRESH_MS && it.accuracy <= 100 }
                .minByOrNull { it.accuracy }
                ?.let { return answer(it) }
            // The network finds the phone indoors too, unlike the satellites.
            val provider = listOf("fused", LocationManager.NETWORK_PROVIDER, LocationManager.GPS_PROVIDER)
                .firstOrNull { it in providers } ?: return answer(null)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                manager.getCurrentLocation(provider, null, context.mainExecutor) { answer(it) }
                return
            }
            var waiting = true
            val main = Handler(Looper.getMainLooper())
            val listener = object : LocationListener {
                override fun onLocationChanged(location: Location) {
                    if (waiting) {
                        waiting = false
                        manager.removeUpdates(this)
                        answer(location)
                    }
                }

                @Deprecated("Called before Android 10")
                override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) = Unit
                override fun onProviderEnabled(provider: String) = Unit
                override fun onProviderDisabled(provider: String) = Unit
            }
            manager.requestLocationUpdates(provider, 0, 0f, listener, Looper.getMainLooper())
            main.postDelayed({
                if (waiting) {
                    waiting = false
                    manager.removeUpdates(listener)
                    answer(null)
                }
            }, 30_000)
        } catch (e: SecurityException) {
            answer(null)
        }
    }

    private const val FRESH_MS = 2 * 60_000L
}

/** The proximity alert around home (only the system's, not exported). */
class HomeAwayReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (!intent.hasExtra(LocationManager.KEY_PROXIMITY_ENTERING)) return
        val entering = intent.getBooleanExtra(LocationManager.KEY_PROXIMITY_ENTERING, false)
        val pending = goAsync()
        Executors.newSingleThreadExecutor().execute {
            try {
                HomeAway.crossed(context.applicationContext, entering)
            } finally {
                pending.finish()
            }
        }
    }
}

/** On the home Wi-Fi at last: tells the bridge what it has not heard. */
class HomeAwayJob : JobService() {
    override fun onStartJob(params: JobParameters): Boolean {
        Thread { jobFinished(params, !HomeAway.tell(applicationContext)) }.start()
        return true
    }

    override fun onStopJob(params: JobParameters) = true
}

/** After a restart the proximity alert is gone: set it again. */
class HomeAwayBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED) {
            HomeAway.register(context.applicationContext)
        }
    }
}

/**
 * `com.lumifx/home_away`: the location permission (also in the
 * background), where the phone is now, and the settings.
 */
class HomeAwayChannel(
    private val activity: Activity,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler {

    private val channel = MethodChannel(messenger, "com.lumifx/home_away").also {
        it.setMethodCallHandler(this)
    }
    private var pending: MethodChannel.Result? = null
    private val main = Handler(Looper.getMainLooper())

    /**
     * Saving waits for a crossing that is being told to the bridge, which
     * may take many seconds: never on the main thread.
     */
    private val worker = Executors.newSingleThreadExecutor()

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "requestAccess" -> {
                pending?.success(false)
                pending = result
                if (!HomeAway.hasLocation(activity)) {
                    activity.requestPermissions(
                        arrayOf(
                            Manifest.permission.ACCESS_FINE_LOCATION,
                            Manifest.permission.ACCESS_COARSE_LOCATION,
                        ),
                        FOREGROUND,
                    )
                } else {
                    askBackground()
                }
            }
            "currentLocation" -> {
                HomeAway.currentLocation(activity) { location ->
                    result.success(
                        location?.let {
                            mapOf("latitude" to it.latitude, "longitude" to it.longitude)
                        },
                    )
                }
            }
            "configure" -> {
                val config = (call.arguments as? Map<*, *>)?.let { JSONObject(it).toString() }
                val context = activity.applicationContext
                worker.execute {
                    try {
                        HomeAway.save(context, config)
                        HomeAway.register(context)
                        main.post { result.success(null) }
                    } catch (e: Exception) {
                        main.post { result.error("store", e.message, null) }
                    }
                }
            }
            else -> result.notImplemented()
        }
    }

    private fun askBackground() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q ||
            activity.checkSelfPermission(Manifest.permission.ACCESS_BACKGROUND_LOCATION) ==
            PackageManager.PERMISSION_GRANTED
        ) {
            answer(true)
            return
        }
        activity.requestPermissions(
            arrayOf(Manifest.permission.ACCESS_BACKGROUND_LOCATION), BACKGROUND)
    }

    private fun answer(granted: Boolean) {
        pending?.success(granted)
        pending = null
    }

    /** The answers to this channel's requests; false for any other. */
    fun onRequestPermissionsResult(requestCode: Int, grantResults: IntArray): Boolean {
        when (requestCode) {
            FOREGROUND -> {
                if (grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED) {
                    askBackground()
                } else {
                    answer(false)
                }
            }
            BACKGROUND -> answer(grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED)
            else -> return false
        }
        return true
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        worker.shutdown()
        answer(false)
    }

    companion object {
        private const val FOREGROUND = 4209
        private const val BACKGROUND = 4210
    }
}
