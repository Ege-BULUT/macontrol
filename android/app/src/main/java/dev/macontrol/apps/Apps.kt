package dev.macontrol.apps

import android.app.AppOpsManager
import android.app.usage.StorageStatsManager
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.os.Build
import android.os.Process
import android.os.storage.StorageManager
import dev.macontrol.core.Flag
import dev.macontrol.core.ScanTree
import java.io.IOException

/** `data` holds everything the app saved, its cache left out. Sizes are -1 until the user lets macontrol read them. */
class App(
    val id: String, val name: String, val version: String?, val isSystem: Boolean, val isEnabled: Boolean, val hasScreen: Boolean,
    val code: Long, val data: Long, val cache: Long, val installed: Long, /** 0: not in the last two years, or unknown. */ val used: Long,
) {
    val size get() = if (code < 0) -1 else code + data + cache
}

/** Reads what is installed. Removing is Android's own dialog. */
class Apps(internal val context: Context) {
    internal val packages: PackageManager = context.packageManager

    val hasUsageAccess: Boolean
        get() = context.getSystemService(AppOpsManager::class.java)
            .unsafeCheckOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), context.packageName) == AppOpsManager.MODE_ALLOWED

    fun all(): List<App> {
        val stats = context.getSystemService(StorageStatsManager::class.java)
        val canRead = hasUsageAccess
        val end = System.currentTimeMillis()
        val used = if (canRead) context.getSystemService(UsageStatsManager::class.java).queryAndAggregateUsageStats(end - 2 * 365 * 86_400_000L, end) else emptyMap()
        return packages.getInstalledApplications(0).mapNotNull { info ->
            // Removed while this runs.
            val entry = try { packages.getPackageInfo(info.packageName, 0) } catch (_: PackageManager.NameNotFoundException) { return@mapNotNull null }
            val size = if (!canRead) null else try {
                stats.queryStatsForPackage(StorageManager.UUID_DEFAULT, info.packageName, Process.myUserHandle())
            } catch (_: IOException) { null } catch (_: PackageManager.NameNotFoundException) { null }
            App(
                info.packageName, packages.getApplicationLabel(info).toString(), entry.versionName, info.flags and ApplicationInfo.FLAG_SYSTEM != 0, info.enabled,
                packages.getLaunchIntentForPackage(info.packageName) != null,
                size?.appBytes ?: -1, size?.let { maxOf(0, it.dataBytes - it.cacheBytes) } ?: -1, size?.cacheBytes ?: -1, entry.firstInstallTime,
                used[info.packageName]?.lastTimeUsed ?: 0,
            )
        }.sortedBy { it.name.lowercase() }
    }

    /** Names of the apps whose files are not leftovers. Since Android 15 an app can be archived: gone, but its files wait for it. */
    fun ids(): Set<String> = (
        if (Build.VERSION.SDK_INT < 35) packages.getInstalledApplications(0)
        else packages.getInstalledApplications(PackageManager.ApplicationInfoFlags.of(PackageManager.MATCH_ARCHIVED_PACKAGES))
        ).mapTo(HashSet()) { it.packageName }

    fun icon(id: String) = try { packages.getApplicationIcon(id) } catch (_: PackageManager.NameNotFoundException) { null }
}

/**
 * Adds what the apps take up to a scan, as numbers from Android: no app can look into another one's folders. An app's
 * folder in `Android/media` can be scanned, and Android counts it with the app's data, so it is taken off here.
 */
fun ScanTree.addApps(apps: List<App>) {
    val counted = counted(apps)
    if (counted.isEmpty()) return
    fun child(node: Int, name: String) = children(node).firstOrNull { name(it).equals(name, true) }
    fun bytes(node: Int): Long = size(node) + children(node).sumOf { bytes(it) }
    val media = child(0, "Android")?.let { child(it, "media") }
    val folder = add(0, "Apps", 0, Flag.FOLDER or Flag.REPORTED)
    for (app in counted) {
        val scanned = media?.let { child(it, app.id) }?.let { bytes(it) } ?: 0
        val node = add(folder, app.name, 0, Flag.FOLDER or Flag.REPORTED)
        for ((name, size) in listOf("App" to app.code, "Data" to maxOf(0, app.data - scanned), "Cache" to app.cache)) if (size > 0) add(node, name, size, Flag.REPORTED)
    }
}

private fun counted(apps: List<App>) = apps.filter { it.size > 0 }

/** The app that a piece of "Apps" stands for. By its place in `addApps`: two apps can have one name, and only one of them is meant. */
fun ScanTree.app(node: Int, apps: List<App>): App? {
    val place = path(node).getOrNull(2) ?: return null
    return counted(apps).getOrNull(children(parent(place)).indexOf(place))
}

/** App names that are also names people and cameras give to folders: a camera app must not claim `DCIM/Camera`. */
private val EVERYDAY = setOf(
    "audio", "backup", "backups", "books", "calls", "camera", "documents", "download", "downloads", "files", "gallery", "images", "maps", "movies", "music", "notes", "photos", "pictures", "podcasts",
    "recorder", "recordings", "scans", "screenshots", "videos", "voicerecorder",
)

/** Folders that carry an app's name: they stay when it is uninstalled. `Android/media/<package>` goes with the app. */
fun leftovers(app: App, tree: ScanTree): List<Int> {
    fun plain(name: String) = name.lowercase().filter { it.isLetterOrDigit() }
    val names = setOf(plain(app.name), plain(app.id)).filter { it.length > 2 && it !in EVERYDAY }
    val places = listOf(0) + tree.children(0).filter { tree.name(it) in setOf("Pictures", "Movies", "Music", "Documents", "Download", "DCIM") }
    return places.flatMap { tree.children(it) }.filter { tree.has(it, Flag.FOLDER) && !tree.has(it, Flag.REPORTED) && plain(tree.name(it)) in names }
}
