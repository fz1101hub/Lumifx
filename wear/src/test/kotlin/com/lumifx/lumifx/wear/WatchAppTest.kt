package com.lumifx.lumifx.wear

import android.graphics.Bitmap
import android.graphics.Canvas
import androidx.activity.ComponentActivity
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.hasScrollToIndexAction
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollToNode
import java.io.File
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flowOf
import org.junit.Assert.assertEquals
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

private const val CONTENT = """{"title":"Favourites","empty":"","effects":[
    {"id":"ocean","name":"Ocean","colors":[4279592384,4278223103],
     "link":"lumifx://app/play/ocean"},
    {"id":"sunset","name":"Sunset","colors":[4294934352],
     "link":"lumifx://app/play/sunset"},
    {"id":"broken","name":"No link"}]}"""

private class FakePhone(
    effects: List<WatchEffect> = WatchContent.parse(CONTENT),
    private val answer: Answer = Answer.DONE,
) : Phone {
    val opened = mutableListOf<String>()
    override val favourites: Flow<List<WatchEffect>> = flowOf(effects)

    override suspend fun open(link: String): Answer {
        opened += link
        return answer
    }
}

@RunWith(RobolectricTestRunner::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(sdk = [34], qualifiers = "w227dp-h227dp-small-notlong-round-watch-xhdpi")
class WatchAppTest {
    @get:Rule
    val compose = createAndroidComposeRule<ComponentActivity>()

    private fun scrollTo(text: String) =
        compose.onNode(hasScrollToIndexAction()).performScrollToNode(hasText(text))

    /** For the Play listing, with LUMIFX_SCREENSHOTS=1. */
    private fun screenshot(name: String) {
        if (System.getenv("LUMIFX_SCREENSHOTS") == null) {
            return
        }
        val file = File("build/screenshots/$name.png").apply { parentFile!!.mkdirs() }
        compose.waitForIdle()
        val view = compose.activity.window.decorView
        val image = Bitmap.createBitmap(view.width, view.height, Bitmap.Config.ARGB_8888)
        compose.runOnUiThread { view.draw(Canvas(image)) }
        file.outputStream().use { image.compress(Bitmap.CompressFormat.PNG, 100, it) }
    }

    @Test
    fun favouritesPlayOnThePhone() {
        val phone = FakePhone()
        compose.setContent { WatchApp(phone) }
        compose.onNodeWithText("Stop").assertIsDisplayed().performClick()
        compose.onNodeWithText("Done").assertExists()
        screenshot("1_controls")
        scrollTo("Sunset")
        screenshot("2_favourites")
        compose.onNodeWithText("Sunset").performClick()
        compose.waitForIdle()
        assertEquals(listOf("lumifx://app/stop", "lumifx://app/play/sunset"), phone.opened)
        compose.onNodeWithText("No link").assertDoesNotExist()
    }

    @Test
    fun aPhoneAsleepOrFarSaysSo() {
        compose.setContent { WatchApp(FakePhone(answer = Answer.OUT_OF_REACH)) }
        compose.onNodeWithText("Bedtime").performClick()
        compose.onNodeWithText("Your phone is out of reach", substring = true).assertExists()
    }

    @Test
    @Config(qualifiers = "+it")
    fun withoutFavouritesItSaysHowToHaveSome() {
        compose.setContent { WatchApp(FakePhone(effects = emptyList())) }
        val hint = RuntimeEnvironment.getApplication().getString(R.string.empty)
        assertEquals(true, hint.startsWith("Aggiungi effetti"))
        scrollTo(hint)
        compose.onNodeWithText(hint).assertIsDisplayed()
    }

    @Test
    fun anythingElseFromThePhoneIsNoFavourite() {
        for (json in listOf(null, "", "[]", "{\"effects\":3}", "{\"effects\":[1]}")) {
            assertEquals(emptyList<WatchEffect>(), WatchContent.parse(json))
        }
        assertEquals(listOf("Ocean", "Sunset"), WatchContent.parse(CONTENT).map { it.name })
        assertEquals(0xFFFF7F50.toInt(), WatchContent.parse(CONTENT)[1].colors.single())
    }
}
