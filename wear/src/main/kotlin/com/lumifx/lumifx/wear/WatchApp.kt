package com.lumifx.lumifx.wear

import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.produceState
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.luminance
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.wear.compose.foundation.lazy.ScalingLazyColumn
import androidx.wear.compose.foundation.lazy.items
import androidx.wear.compose.foundation.lazy.rememberScalingLazyListState
import androidx.wear.compose.material3.AppScaffold
import androidx.wear.compose.material3.Button
import androidx.wear.compose.material3.ButtonDefaults
import androidx.wear.compose.material3.FilledTonalButton
import androidx.wear.compose.material3.ListHeader
import androidx.wear.compose.material3.MaterialTheme
import androidx.wear.compose.material3.ScreenScaffold
import androidx.wear.compose.material3.Text
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

private const val STOP = "lumifx://app/stop"
private const val BEDTIME = "lumifx://app/bedtime"

@Composable
fun WatchApp(phone: Phone) {
    val favourites by produceState<List<WatchEffect>?>(null, phone) {
        phone.favourites.collect { value = it }
    }
    var answer by remember { mutableStateOf<Answer?>(null) }
    var busy by remember { mutableStateOf(false) }
    val scope = rememberCoroutineScope()
    val haptics = LocalHapticFeedback.current

    fun open(link: String) {
        if (busy) {
            return
        }
        busy = true
        haptics.performHapticFeedback(HapticFeedbackType.LongPress)
        scope.launch {
            answer = phone.open(link)
            busy = false
        }
    }

    LaunchedEffect(answer) {
        if (answer != null) {
            delay(4_000)
            answer = null
        }
    }

    MaterialTheme {
        AppScaffold {
            val list = rememberScalingLazyListState(initialCenterItemIndex = 1)
            ScreenScaffold(scrollState = list) { padding ->
                ScalingLazyColumn(state = list, contentPadding = padding) {
                    item {
                        ListHeader {
                            Text(
                                when (answer) {
                                    null -> "LumiFX"
                                    Answer.DONE -> stringResource(R.string.sent)
                                    Answer.ON_PHONE -> stringResource(R.string.look_at_phone)
                                    Answer.OUT_OF_REACH -> stringResource(R.string.out_of_reach)
                                },
                                textAlign = TextAlign.Center,
                            )
                        }
                    }
                    item {
                        Button(
                            onClick = { open(STOP) },
                            enabled = !busy,
                            modifier = Modifier.fillMaxWidth(),
                            label = { Text(stringResource(R.string.stop)) },
                        )
                    }
                    item {
                        FilledTonalButton(
                            onClick = { open(BEDTIME) },
                            enabled = !busy,
                            modifier = Modifier.fillMaxWidth(),
                            label = { Text(stringResource(R.string.bedtime)) },
                        )
                    }
                    if (favourites.isNullOrEmpty()) {
                        item {
                            Text(
                                stringResource(R.string.empty),
                                modifier = Modifier.padding(horizontal = 12.dp, vertical = 8.dp),
                                style = MaterialTheme.typography.bodySmall,
                                textAlign = TextAlign.Center,
                            )
                        }
                    } else {
                        item { ListHeader { Text(stringResource(R.string.favourites)) } }
                        items(favourites.orEmpty(), key = { it.link }) { effect ->
                            EffectButton(effect, enabled = !busy) { open(effect.link) }
                        }
                    }
                }
            }
        }
    }
}

/** In the effect's own colour, with a text that reads on it. */
@Composable
private fun EffectButton(effect: WatchEffect, enabled: Boolean, onClick: () -> Unit) {
    val color = effect.colors.firstOrNull()?.let { Color(it) }
        ?: MaterialTheme.colorScheme.surfaceContainer
    Button(
        onClick = onClick,
        enabled = enabled,
        modifier = Modifier.fillMaxWidth(),
        colors = ButtonDefaults.buttonColors(
            containerColor = color,
            contentColor = if (color.luminance() > 0.35f) Color.Black else Color.White,
        ),
        label = { Text(effect.name, maxLines = 2, overflow = TextOverflow.Ellipsis) },
    )
}
