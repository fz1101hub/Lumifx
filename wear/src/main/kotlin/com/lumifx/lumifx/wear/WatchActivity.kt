package com.lumifx.lumifx.wear

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent

/** LumiFX on the wrist: the favourites, Stop and bedtime. */
class WatchActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val phone = PairedPhone(applicationContext)
        setContent { WatchApp(phone) }
    }
}
