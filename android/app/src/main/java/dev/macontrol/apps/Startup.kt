package dev.macontrol.apps

import android.Manifest
import android.app.ActivityManager
import android.app.AppOpsManager
import android.app.usage.UsageStatsManager
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import dev.macontrol.BuildConfig

/** An app that asked Android to start it with the phone. */
class Starter(val id: String, val name: String, val isSystem: Boolean, val state: State) {
    enum class State {
        STARTS,
        /** Someone pressed Force stop: Android starts it no more until it is opened. */
        STOPPED,
        /** Its background use is turned off. Android 16 starts it all the same (tried on one), and lets it do little after that; others may not. */
        LIMITED,
    }
}

/** An app that was on the screen in the last day and is not stopped. `used` in milliseconds. */
class Recent(val id: String, val name: String, val used: Long)

class Memory(val available: Long, val total: Long, val isLow: Boolean)

fun Apps.starters(): List<Starter> = listOf(Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_LOCKED_BOOT_COMPLETED)
    .flatMap { packages.queryBroadcastReceivers(Intent(it), PackageManager.MATCH_DIRECT_BOOT_AWARE or PackageManager.MATCH_DIRECT_BOOT_UNAWARE) }
    .map { it.activityInfo.applicationInfo }.distinctBy { it.packageName }
    // Without this permission Android does not tell it that the phone started.
    .filter { it.packageName != BuildConfig.APPLICATION_ID && packages.checkPermission(Manifest.permission.RECEIVE_BOOT_COMPLETED, it.packageName) == PackageManager.PERMISSION_GRANTED }
    // Parts of Android itself, and what the phone needs, are nothing to change.
    .filter { it.flags and ApplicationInfo.FLAG_SYSTEM == 0 || PreinstalledApps.note(it.packageName)?.let { note -> !note.isNeeded } ?: (packages.getLaunchIntentForPackage(it.packageName) != null) }
    .map { info ->
        val state = if (info.isStopped) Starter.State.STOPPED else if (isLimited(info)) Starter.State.LIMITED else Starter.State.STARTS
        Starter(info.packageName, packages.getApplicationLabel(info).toString(), info.flags and ApplicationInfo.FLAG_SYSTEM != 0, state)
    }.sortedBy { it.name.lowercase() }

/** What the switch for background use on Android's page of the app says. */
private fun Apps.isLimited(info: ApplicationInfo): Boolean = try {
    context.getSystemService(AppOpsManager::class.java).unsafeCheckOpNoThrow("android:run_any_in_background", info.uid, info.packageName) == AppOpsManager.MODE_IGNORED
} catch (_: RuntimeException) {
    // Not a name every Android knows, or one that it keeps to itself.
    false
}

/** Null without usage access. Which apps run right now, and what memory they hold, Android tells no app. */
fun Apps.recent(): List<Recent>? {
    if (!hasUsageAccess) return null
    val now = System.currentTimeMillis()
    val home = packages.resolveActivity(Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME), PackageManager.MATCH_DEFAULT_ONLY)?.activityInfo?.packageName
    return context.getSystemService(UsageStatsManager::class.java).queryAndAggregateUsageStats(now - DAY, now).values
        .filter { it.lastTimeUsed > now - DAY && it.packageName != home && it.packageName != BuildConfig.APPLICATION_ID && PreinstalledApps.note(it.packageName)?.isNeeded != true }
        .mapNotNull { usage ->
            val info = try { packages.getApplicationInfo(usage.packageName, 0) } catch (_: PackageManager.NameNotFoundException) { return@mapNotNull null }
            if (info.isStopped || packages.getLaunchIntentForPackage(info.packageName) == null) null else Recent(info.packageName, packages.getApplicationLabel(info).toString(), usage.lastTimeUsed)
        }.sortedByDescending { it.used }
}

fun Apps.memory(): Memory = ActivityManager.MemoryInfo().also(context.getSystemService(ActivityManager::class.java)::getMemoryInfo).let { Memory(it.availMem, it.totalMem, it.lowMemory) }

private val ApplicationInfo.isStopped get() = flags and ApplicationInfo.FLAG_STOPPED != 0
private const val DAY = 86_400_000L
