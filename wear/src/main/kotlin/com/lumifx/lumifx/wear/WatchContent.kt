package com.lumifx.lumifx.wear

import org.json.JSONException
import org.json.JSONObject

/** An effect on the watch: a tap opens [link] on the phone. */
data class WatchEffect(val name: String, val link: String, val colors: List<Int>)

/** What the phone last sent: the favourites, already in its language. */
object WatchContent {
    const val PATH = "/favourites"
    const val KEY = "content"

    fun parse(json: String?): List<WatchEffect> = try {
        val effects = JSONObject(json ?: "{}").optJSONArray("effects")
        (0 until (effects?.length() ?: 0)).mapNotNull { i ->
            val effect = effects!!.optJSONObject(i) ?: return@mapNotNull null
            val name = effect.optString("name")
            val link = effect.optString("link")
            val colors = effect.optJSONArray("colors")
            if (name.isEmpty() || link.isEmpty()) {
                null
            } else {
                WatchEffect(
                    name, link,
                    (0 until (colors?.length() ?: 0)).map { colors!!.optLong(it).toInt() },
                )
            }
        }
    } catch (e: JSONException) {
        emptyList()
    }
}
