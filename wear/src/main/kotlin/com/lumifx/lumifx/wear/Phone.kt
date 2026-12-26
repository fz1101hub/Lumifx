package com.lumifx.lumifx.wear

import android.content.Context
import android.content.Intent
import android.net.Uri
import androidx.concurrent.futures.await
import androidx.wear.remote.interactions.RemoteActivityHelper
import com.google.android.gms.wearable.CapabilityClient
import com.google.android.gms.wearable.DataClient
import com.google.android.gms.wearable.DataEvent
import com.google.android.gms.wearable.DataMapItem
import com.google.android.gms.wearable.Wearable
import kotlinx.coroutines.channels.awaitClose
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.callbackFlow
import kotlinx.coroutines.tasks.await
import kotlinx.coroutines.withTimeoutOrNull

/** What came of a tap. */
enum class Answer {
    /** The phone did it. */
    DONE,

    /** LumiFX opens on the phone, to do it. */
    ON_PHONE,

    OUT_OF_REACH,
}

/** The phone with LumiFX, which moves the lights. */
interface Phone {
    val favourites: Flow<List<WatchEffect>>

    suspend fun open(link: String): Answer
}

/** Over the Wearable Data Layer; the other end is WatchService on the phone. */
class PairedPhone(private val context: Context) : Phone {

    override val favourites = callbackFlow {
        val client = Wearable.getDataClient(context)
        val listener = DataClient.OnDataChangedListener { events ->
            for (event in events) {
                if (event.type == DataEvent.TYPE_CHANGED &&
                    event.dataItem.uri.path == WatchContent.PATH
                ) {
                    trySend(content(DataMapItem.fromDataItem(event.dataItem)))
                }
            }
        }
        client.addListener(listener)
        // What was sent before, also by a phone not near now.
        try {
            val items = client.dataItems.await()
            items.filter { it.uri.path == WatchContent.PATH }
                .forEach { trySend(content(DataMapItem.fromDataItem(it))) }
            items.release()
        } catch (e: Exception) {
            // The watch has no Data Layer now: it stays empty, and says so.
        }
        awaitClose { client.removeListener(listener) }
    }

    private fun content(item: DataMapItem) =
        WatchContent.parse(item.dataMap.getString(WatchContent.KEY))

    override suspend fun open(link: String): Answer = try {
        val nodes = Wearable.getCapabilityClient(context)
            .getCapability("lumifx_phone", CapabilityClient.FILTER_REACHABLE).await().nodes
        val node = nodes.firstOrNull { it.isNearby } ?: nodes.firstOrNull()
        if (node == null) {
            Answer.OUT_OF_REACH
        } else {
            // LumiFX does it itself when it is at work; otherwise only
            // opening it on the phone makes it move the lights.
            val done = withTimeoutOrNull(4_000) {
                Wearable.getMessageClient(context)
                    .sendRequest(node.id, "/open", link.toByteArray()).await()
            }
            if (done?.firstOrNull() == 1.toByte()) {
                Answer.DONE
            } else {
                RemoteActivityHelper(context).startRemoteActivity(
                    Intent(Intent.ACTION_VIEW, Uri.parse(link))
                        .addCategory(Intent.CATEGORY_BROWSABLE),
                    node.id,
                ).await()
                Answer.ON_PHONE
            }
        }
    } catch (e: Exception) {
        Answer.OUT_OF_REACH
    }
}
