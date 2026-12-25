package dev.macontrol

import android.app.Application
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageInstaller
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.core.content.ContextCompat
import androidx.core.content.IntentCompat
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import org.json.JSONArray
import org.json.JSONException
import org.json.JSONObject
import java.io.IOException
import java.io.InputStream
import java.net.URL
import javax.net.ssl.HttpsURLConnection

/** A newer release, and where its file is. `page` says what changed, for a browser. */
data class Update(val version: String, val file: String, val size: Long, val page: String)

/** The list of releases on GitHub, the one address the app reads from. The phone's half of `Updates.swift`, with the same rules. */
object UpdateFeed {
    const val ADDRESS = "https://api.github.com/repos/Ege-BULUT/macontrol/releases?per_page=30"
    private const val RELEASES = "https://github.com/Ege-BULUT/macontrol/releases"
    private val number = Regex("[0-9]{1,6}\\.[0-9]{1,6}\\.[0-9]{1,6}")
    private val order = compareBy<List<Int>>({ it[0] }, { it[1] }, { it[2] })

    /** Three numbers and nothing else: a candidate (0.5.0-rc.1) is never offered. */
    private fun parts(text: String) = if (number.matches(text)) text.split('.').map { it.toInt() } else null

    fun isNewer(one: String, than: String): Boolean {
        return order.compare(parts(one) ?: return false, parts(than) ?: return false) > 0
    }

    /**
     * The newest release for Android after `current`. Null also when its address leads anywhere but to this project's releases:
     * Android compares the signature before it installs, but nothing else should be fetched in the first place.
     */
    @Throws(JSONException::class)
    fun newest(text: String, current: String): Update? {
        val releases = JSONArray(text)
        return (0 until releases.length()).mapNotNull { index ->
            val release = releases.getJSONObject(index)
            val tag = release.getString("tag_name")
            val version = tag.removePrefix("android-v")
            if (release.getBoolean("draft") || release.getBoolean("prerelease") || version == tag || !isNewer(version, current)) return@mapNotNull null
            val name = "macontrol-android-$version.apk"
            val assets = release.getJSONArray("assets")
            val asset = (0 until assets.length()).map { assets.getJSONObject(it) }.firstOrNull { it.getString("name") == name } ?: return@mapNotNull null
            val file = asset.getString("browser_download_url")
            if (file == "$RELEASES/download/$tag/$name") Update(version, file, asset.getLong("size"), "$RELEASES/tag/$tag") else null
        }.maxWithOrNull { one, other -> order.compare(parts(one.version), parts(other.version)) }
    }
}

/**
 * Looks each time the app is opened, and once a day while it stays open, whether there is a newer macontrol. When the user presses the button it hands the file to Android, which
 * takes it only with the signature of the macontrol that is installed, and asks the user once more.
 */
class Updates(private val app: Application, private val scope: CoroutineScope) {
    private val settings = app.getSharedPreferences("updates", 0)
    /** A build from the source has another signature: Android would refuse every release over it. */
    val canCheck = !BuildConfig.DEBUG
    val current: String = BuildConfig.VERSION_NAME

    var isOn by mutableStateOf(canCheck && settings.getBoolean("on", true))
        private set
    var available by mutableStateOf(remembered())
        private set
    var checkedAt by mutableStateOf(settings.getLong("checked", 0))
        private set
    var isChecking by mutableStateOf(false)
        private set
    /** How much is downloaded, from 0 to 1. Null when nothing is. */
    var progress by mutableStateOf<Float?>(null)
        private set
    var problem by mutableStateOf<String?>(null)
        private set

    init {
        ContextCompat.registerReceiver(app, object : BroadcastReceiver() {
            override fun onReceive(context: Context, intent: Intent) = answered(intent)
        }, IntentFilter(ANSWER), ContextCompat.RECEIVER_NOT_EXPORTED)
    }

    fun turn(on: Boolean) {
        isOn = on
        settings.edit().putBoolean("on", on).apply()
    }

    /** Every opening looks once. Coming back from another app is none. */
    private var hasLooked = false
    fun closed() { hasLooked = false }

    /** A clock that was set back makes it due as well, or it could stay quiet for years. */
    fun checkWhenDue() {
        if (!isOn || hasLooked && System.currentTimeMillis() - checkedAt in 0 until DAY) return
        hasLooked = true
        check()
    }

    fun check() {
        if (!canCheck || isChecking || progress != null) return
        isChecking = true
        problem = null
        // Before the answer: without a network it tries again at the next opening or tomorrow, not each time the app comes to the front.
        checkedAt = System.currentTimeMillis()
        settings.edit().putLong("checked", checkedAt).apply()
        scope.launch {
            try {
                val text = withContext(Dispatchers.IO) { open(UpdateFeed.ADDRESS).use { it.readBytes().decodeToString() } }
                available = UpdateFeed.newest(text, current)
                settings.edit().putString("found", available?.let { JSONObject(mapOf("version" to it.version, "file" to it.file, "size" to it.size, "page" to it.page)).toString() }).apply()
            } catch (_: IOException) {
                problem = "Could not read the list of releases."
            } catch (_: JSONException) {
                problem = "Could not read the list of releases."
            }
            isChecking = false
        }
    }

    fun install() {
        val update = available ?: return
        if (progress != null) return
        progress = 0f
        problem = null
        scope.launch {
            try {
                withContext(Dispatchers.IO) { handOver(update) }
            } catch (_: IOException) {
                progress = null
                problem = "The download did not finish."
            }
        }
    }

    private suspend fun handOver(update: Update) {
        val installer = app.packageManager.packageInstaller
        // What an earlier try left behind.
        for (old in installer.mySessions) installer.abandonSession(old.sessionId)
        val wanted = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL)
        wanted.setAppPackageName(app.packageName)
        wanted.setSize(update.size)
        val id = installer.createSession(wanted)
        try {
            installer.openSession(id).use { session ->
                open(update.file).use { from ->
                    session.openWrite("macontrol", 0, update.size).use { to ->
                        val part = ByteArray(1 shl 16)
                        var done = 0L
                        while (true) {
                            val count = from.read(part)
                            if (count < 0) break
                            done += count
                            if (done > update.size) throw IOException("More than announced")
                            to.write(part, 0, count)
                            withContext(Dispatchers.Main) { progress = done.toFloat() / update.size }
                        }
                        if (done < update.size) throw IOException("Less than announced")
                        session.fsync(to)
                    }
                }
                // Mutable: Android adds its answer to it.
                val answer = Intent(ANSWER).setPackage(app.packageName)
                session.commit(PendingIntent.getBroadcast(app, id, answer, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE).intentSender)
            }
        } catch (error: IOException) {
            installer.abandonSession(id)
            throw error
        }
    }

    /** Success is never heard of: by then Android has ended this app, to put the new one in its place. */
    private fun answered(intent: Intent) {
        progress = null
        when (intent.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE)) {
            PackageInstaller.STATUS_PENDING_USER_ACTION ->
                IntentCompat.getParcelableExtra(intent, Intent.EXTRA_INTENT, Intent::class.java)?.let { app.startActivity(it.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)) }
            PackageInstaller.STATUS_SUCCESS, PackageInstaller.STATUS_FAILURE_ABORTED -> Unit
            PackageInstaller.STATUS_FAILURE_STORAGE -> problem = "There is not enough free space to install it."
            else -> problem = "Android did not install it."
        }
    }

    /** Names macontrol and nothing else: by default the phone's model goes along. */
    private fun open(address: String): InputStream {
        val connection = URL(address).openConnection() as HttpsURLConnection
        connection.setRequestProperty("User-Agent", "macontrol")
        connection.connectTimeout = 30_000
        connection.readTimeout = 30_000
        if (connection.responseCode != 200) throw IOException("${connection.responseCode}")
        return connection.inputStream
    }

    private fun remembered(): Update? = try {
        settings.getString("found", null)?.let { JSONObject(it) }?.let { Update(it.getString("version"), it.getString("file"), it.getLong("size"), it.getString("page")) }
            ?.takeIf { UpdateFeed.isNewer(it.version, BuildConfig.VERSION_NAME) }
    } catch (_: JSONException) { null }

    private companion object {
        const val ANSWER = "dev.macontrol.UPDATE"
        const val DAY = 24 * 60 * 60 * 1000L
    }
}
