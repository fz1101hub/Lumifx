package com.lumifx.lumifx

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.location.LocationManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * `com.lumifx/nearby`: until Android 11 a phone finds nothing over
 * Bluetooth while its location is switched off, and does not say so.
 * `isBlind` tells whether that is the case, `wantsLocation` whether the
 * phone is one of those (they want to be let know the location for any use
 * of Bluetooth, too). `openLocation` opens the page
 * with the switch, `openApp` the one with what the app may do. Nobody reads
 * where the phone is.
 */
class NearbyChannel(
    private val activity: Activity,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler {

    private val channel = MethodChannel(messenger, "com.lumifx/nearby").also {
        it.setMethodCallHandler(this)
    }

    private val wantsLocation = Build.VERSION.SDK_INT < Build.VERSION_CODES.S

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "wantsLocation" -> result.success(wantsLocation)
            "isBlind" -> result.success(wantsLocation && !locationIsOn())
            "openLocation" -> {
                show(Intent(Settings.ACTION_LOCATION_SOURCE_SETTINGS))
                result.success(null)
            }
            "openApp" -> {
                show(
                    Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                        .setData(Uri.fromParts("package", activity.packageName, null)))
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
    }

    private fun show(page: Intent) {
        try {
            activity.startActivity(page)
        } catch (e: ActivityNotFoundException) {
            activity.startActivity(Intent(Settings.ACTION_SETTINGS))
        }
    }

    private fun locationIsOn(): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val manager = activity.getSystemService(Context.LOCATION_SERVICE) as LocationManager
            return manager.isLocationEnabled
        }
        @Suppress("DEPRECATION")
        return Settings.Secure.getInt(
            activity.contentResolver,
            Settings.Secure.LOCATION_MODE,
            Settings.Secure.LOCATION_MODE_OFF,
        ) != Settings.Secure.LOCATION_MODE_OFF
    }
}
