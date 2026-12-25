package dev.macontrol

import org.json.JSONArray
import org.json.JSONException
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

class UpdatesTest {
    private fun release(
        version: String, tag: String = "android-v$version", draft: Boolean = false, prerelease: Boolean = false,
        address: String = "https://github.com/Ege-BULUT/macontrol/releases/download/$tag/macontrol-android-$version.apk",
    ) = JSONObject(mapOf("tag_name" to tag, "draft" to draft, "prerelease" to prerelease)).put(
        "assets", JSONArray()
            .put(JSONObject(mapOf("name" to "macontrol-android-$version.apk.sha256", "size" to 90, "browser_download_url" to "$address.sha256")))
            .put(JSONObject(mapOf("name" to "macontrol-android-$version.apk", "size" to 2_000_000, "browser_download_url" to address))),
    )

    private fun newest(vararg releases: JSONObject) = UpdateFeed.newest(JSONArray(releases.toList()).toString(), "0.4.0")

    @Test fun theNewestWins() {
        val found = newest(release("0.4.1"), release("0.10.0"), release("0.9.0"), release("0.3.0"))
        assertEquals("0.10.0", found?.version)
        assertEquals("https://github.com/Ege-BULUT/macontrol/releases/tag/android-v0.10.0", found?.page)
        assertEquals(2_000_000L, found?.size)
        assertNull(newest(release("0.4.0"), release("0.3.9")))
    }

    /** The Mac's releases are in the same list. */
    @Test fun onlyFinishedReleasesForAndroidCount() {
        assertNull(newest(release("0.5.0", tag = "v0.5.0"), release("0.6.0", draft = true), release("0.7.0", prerelease = true), release("0.8.0-rc.1")))
    }

    @Test fun aFileFromAnotherPlaceIsNotOffered() {
        assertNull(newest(release("0.5.0", address = "https://example.com/macontrol-android-0.5.0.apk")))
        assertNull(newest(release("0.5.0", address = "https://github.com/someone/macontrol/releases/download/android-v0.5.0/macontrol-android-0.5.0.apk")))
    }

    @Test fun anAnswerThatIsNoListOfReleasesIsAnError() {
        assertThrows(JSONException::class.java) { UpdateFeed.newest("{\"message\":\"rate limit\"}", "0.4.0") }
        assertThrows(JSONException::class.java) { UpdateFeed.newest("", "0.4.0") }
    }

    @Test fun numbersCompareAsNumbers() {
        assertTrue(UpdateFeed.isNewer("0.10.0", "0.9.9"))
        assertFalse(UpdateFeed.isNewer("0.4.0", "0.4.0"))
        assertFalse(UpdateFeed.isNewer("0.5", "0.4.0"))
        assertFalse(UpdateFeed.isNewer("99999999999.0.0", "0.4.0"))
    }

    /** "Reads the list of releases, and nothing else": the app has the INTERNET permission for this one file. */
    @Test fun nothingElseReachesTheNetwork() {
        val network = Regex("""\bURL\(|URLConnection|Socket|WebView|DownloadManager|HttpClient|PackageInstaller\b""")
        val sources = File("src/main/java/dev/macontrol")
        val offenders = sources.walk().filter { it.extension == "kt" && it.name != "Updates.kt" && network.containsMatchIn(it.readText()) }.map { it.name }.toList()
        assertEquals(emptyList<String>(), offenders)
        assertTrue("The pattern still finds the one that is allowed", network.containsMatchIn(File(sources, "Updates.kt").readText()))
    }
}
