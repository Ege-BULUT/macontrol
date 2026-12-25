package dev.macontrol

import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.res.Configuration
import android.net.Uri
import android.os.Bundle
import android.os.SystemClock
import android.os.storage.StorageManager
import android.provider.Settings
import android.webkit.MimeTypeMap
import android.widget.Toast
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.result.contract.ActivityResultContracts
import androidx.core.content.FileProvider
import dev.macontrol.ui.Root
import java.io.File

class MainActivity : ComponentActivity() {
    private val model get() = (application as Macontrol).model
    private var afterSettings: (() -> Unit)? = null
    private val visit = registerForActivityResult(ActivityResultContracts.StartActivityForResult()) {
        model.refresh()
        afterSettings?.invoke()
        afterSettings = null
    }

    override fun onCreate(state: Bundle?) {
        enableEdgeToEdge()
        super.onCreate(state)
        setContent { Root(model, this) }
    }

    /** The status bar's icons follow a switch between light and dark. */
    override fun onConfigurationChanged(new: Configuration) {
        super.onConfigurationChanged(new)
        enableEdgeToEdge()
    }

    override fun onResume() {
        super.onResume()
        model.refresh()
    }

    override fun onDestroy() {
        if (isFinishing) model.closed()
        super.onDestroy()
    }

    // Everything that only Android can do, in its own screens and dialogs.

    fun askForFiles() = open(Intent(Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION, me), Intent(Settings.ACTION_MANAGE_ALL_FILES_ACCESS_PERMISSION))
    fun askForUsage() = open(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS, me), Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS))
    fun showInfo(id: String) = open(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", id, null)))
    fun browse(address: String) = open(Intent(Intent.ACTION_VIEW, Uri.parse(address)))
    fun clearCaches() = open(Intent(StorageManager.ACTION_CLEAR_APP_CACHE)) { model.scan() }

    /** Android asks the user; `then` runs when its dialog is closed, whatever the answer. */
    private var asked = 0L

    fun uninstall(id: String, then: () -> Unit) {
        // A double tap would open Android's question twice.
        if (SystemClock.uptimeMillis() - asked < 1000) return
        asked = SystemClock.uptimeMillis()
        open(Intent(Intent.ACTION_DELETE, Uri.fromParts("package", id, null)).putExtra(Intent.EXTRA_RETURN_RESULT, true), then = then)
    }

    fun isInstalled(id: String) = try { packageManager.getPackageInfo(id, 0); true } catch (_: android.content.pm.PackageManager.NameNotFoundException) { false }

    /** Opens a file in whatever app shows its kind, read-only. */
    fun view(path: String) {
        val type = MimeTypeMap.getSingleton().getMimeTypeFromExtension(path.substringAfterLast('.', "").lowercase()) ?: "*/*"
        val uri = try { FileProvider.getUriForFile(this, "dev.macontrol.files", File(path)) } catch (_: IllegalArgumentException) { return say("Only files in the phone's own storage can be opened") }
        open(Intent(Intent.ACTION_VIEW).setDataAndType(uri, type).addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION))
    }

    private val me get() = Uri.fromParts("package", packageName, null)

    private fun open(vararg intents: Intent, then: (() -> Unit)? = null) {
        for (intent in intents) {
            try {
                afterSettings = then
                return visit.launch(intent)
            } catch (_: ActivityNotFoundException) {
            }
        }
        say("No app on this phone can open it")
    }

    private fun say(text: String) = Toast.makeText(this, text, Toast.LENGTH_LONG).show()
}
