package com.lumifx.lumifx

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.BitmapFactory
import android.net.Uri
import android.os.Build
import android.view.View
import android.widget.RemoteViews
import org.json.JSONObject
import java.io.File
import java.util.Calendar
import java.util.TimeZone

/**
 * The home-screen widget of the next day waited for: its picture, and the
 * sleeps left in large figures. The days and their pictures come from the
 * app (see [CountdownData]); the sleeps are counted here, and again every
 * midnight, as the app may not be opened until the day comes.
 */
class CountdownWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        if (ids.isNotEmpty()) {
            manager.updateAppWidget(ids, views(context))
            wakeTomorrow(context)
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        when (intent.action) {
            TOMORROW, Intent.ACTION_TIME_CHANGED, Intent.ACTION_TIMEZONE_CHANGED ->
                updateAll(context)
        }
    }

    override fun onDisabled(context: Context) {
        context.getSystemService(AlarmManager::class.java)?.cancel(tomorrow(context))
    }

    companion object {
        private const val TOMORROW = "com.lumifx.lumifx.COUNTDOWN_TOMORROW"

        /** Redraws every placed widget, if there is any. */
        fun updateAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context) ?: return
            val ids = manager.getAppWidgetIds(name(context))
            if (ids.isNotEmpty()) {
                manager.updateAppWidget(ids, views(context))
                wakeTomorrow(context)
            }
        }

        /** Whether the home screen lets an app ask for a widget. */
        fun canPin(context: Context): Boolean =
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                AppWidgetManager.getInstance(context)?.isRequestPinAppWidgetSupported == true

        fun pin(context: Context) {
            if (canPin(context) && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                AppWidgetManager.getInstance(context)
                    .requestPinAppWidget(name(context), null, null)
            }
        }

        private fun name(context: Context) =
            ComponentName(context, CountdownWidgetProvider::class.java)

        private fun tomorrow(context: Context): PendingIntent = PendingIntent.getBroadcast(
            context, 0,
            Intent(TOMORROW).setComponent(name(context)),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )

        /** Just after midnight, or when the phone is next used after that. */
        private fun wakeTomorrow(context: Context) {
            val midnight = Calendar.getInstance().apply {
                add(Calendar.DAY_OF_YEAR, 1)
                set(Calendar.HOUR_OF_DAY, 0)
                set(Calendar.MINUTE, 0)
                set(Calendar.SECOND, 20)
                set(Calendar.MILLISECOND, 0)
            }
            context.getSystemService(AlarmManager::class.java)
                ?.set(AlarmManager.RTC, midnight.timeInMillis, tomorrow(context))
        }

        private fun views(context: Context): RemoteViews {
            val views = RemoteViews(context.packageName, R.layout.widget_countdown)
            val data = CountdownData.read(context)
            val next = data?.let { next(it) }
            val picture = next?.let { CountdownData.picture(context, it.first.optString("id")) }
            if (picture == null) {
                views.setViewVisibility(R.id.countdown_picture, View.INVISIBLE)
            } else {
                views.setImageViewBitmap(R.id.countdown_picture, picture)
                views.setViewVisibility(R.id.countdown_picture, View.VISIBLE)
            }
            val waiting = if (next == null) View.GONE else View.VISIBLE
            views.setViewVisibility(R.id.countdown_words, waiting)
            views.setViewVisibility(R.id.countdown_name, waiting)
            views.setViewVisibility(
                R.id.countdown_empty, if (next == null) View.VISIBLE else View.GONE)
            var link = "lumifx://app/go/countdowns"
            if (data == null || next == null) {
                data?.optString("empty")?.takeIf { it.isNotEmpty() }?.let {
                    views.setTextViewText(R.id.countdown_empty, it)
                }
            } else {
                val (countdown, sleeps) = next
                val words = data.optString(
                    when (sleeps) {
                        0L -> "today"
                        1L -> "one"
                        else -> "other"
                    })
                views.setTextViewText(R.id.countdown_sleeps, if (sleeps == 0L) "★" else "$sleeps")
                views.setTextViewText(R.id.countdown_label, words)
                views.setTextViewText(R.id.countdown_name, countdown.optString("name"))
                countdown.optString("link").takeIf { it.isNotEmpty() }?.let { link = it }
            }
            val intent = Intent(Intent.ACTION_VIEW, Uri.parse(link), context, MainActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            views.setOnClickPendingIntent(
                android.R.id.background,
                PendingIntent.getActivity(
                    context, 200, intent,
                    PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
                ),
            )
            return views
        }

        /** The first day not past yet, and the sleeps until it. */
        private fun next(data: JSONObject): Pair<JSONObject, Long>? {
            val countdowns = data.optJSONArray("countdowns") ?: return null
            return (0 until countdowns.length())
                .mapNotNull { countdowns.optJSONObject(it) }
                .mapNotNull { c -> sleepsTo(c.optString("date"))?.let { c to it } }
                .filter { it.second >= 0 }
                .minByOrNull { it.second }
        }

        private fun sleepsTo(date: String): Long? {
            val parts = date.split("-").mapNotNull { it.toIntOrNull() }
            if (parts.size != 3) {
                return null
            }
            val now = Calendar.getInstance()
            val today = day(
                now.get(Calendar.YEAR), now.get(Calendar.MONTH) + 1, now.get(Calendar.DAY_OF_MONTH))
            return day(parts[0], parts[1], parts[2]) - today
        }

        /** Days since 1970, the same whatever the clocks do in between. */
        private fun day(year: Int, month: Int, day: Int): Long =
            Calendar.getInstance(TimeZone.getTimeZone("UTC")).apply {
                clear()
                set(year, month - 1, day)
            }.timeInMillis / 86_400_000L
    }
}

/** The days waited for, as last sent by the app over `com.lumifx/widgets`. */
object CountdownData {
    private const val PREFS = "lumifx_widget"
    private const val KEY = "countdowns"

    fun save(context: Context, content: String, pictures: Map<*, *>) {
        val folder = folder(context).apply { mkdirs() }
        val kept = mutableSetOf<String>()
        for ((id, png) in pictures) {
            if (id is String && png is ByteArray) {
                val file = file(folder, id)
                file.writeBytes(png)
                kept += file.name
            }
        }
        folder.listFiles()?.filter { it.name !in kept }?.forEach { it.delete() }
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit().putString(KEY, content).apply()
    }

    fun read(context: Context): JSONObject? = try {
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .getString(KEY, null)?.let { JSONObject(it) }
    } catch (e: Exception) {
        null
    }

    fun picture(context: Context, id: String) =
        BitmapFactory.decodeFile(file(folder(context), id).path)

    private fun folder(context: Context) = File(context.filesDir, "countdown_widget")

    /** Ids are the app's own, but they also come from a backup file. */
    private fun file(folder: File, id: String) =
        File(folder, id.replace(Regex("[^A-Za-z0-9_-]"), "_") + ".png")
}
