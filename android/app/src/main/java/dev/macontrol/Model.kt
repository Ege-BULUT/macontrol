package dev.macontrol

import android.app.Application
import android.app.usage.StorageStatsManager
import android.os.Build
import android.os.Environment
import android.os.storage.StorageManager
import android.provider.Settings
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import dev.macontrol.agent.Plan
import dev.macontrol.apps.App
import dev.macontrol.apps.Apps
import dev.macontrol.apps.addApps
import dev.macontrol.clean.Catalog
import dev.macontrol.clean.Junk
import dev.macontrol.clean.Safety
import dev.macontrol.core.ScanTree
import dev.macontrol.core.Scanner
import dev.macontrol.safety.Entry
import dev.macontrol.safety.Protected
import dev.macontrol.safety.Report
import dev.macontrol.safety.Trash
import dev.macontrol.safety.TrashItem
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import org.json.JSONException
import org.json.JSONObject
import java.nio.file.Path
import java.nio.file.Paths

class Macontrol : Application() {
    val model by lazy { Model(this) }
}

/** The phone's storage, or a memory card. */
data class Volume(val name: String, val path: Path, val isPrimary: Boolean)

class Progress(val files: Int, val bytes: Long)

/** What a confirmation sheet shows: the items, and what happened to them once they were moved. */
class Removal(val items: List<TrashItem>, val isPermanent: Boolean, /** The plan it carries out. */ val plan: Plan? = null) {
    val bytes = items.sumOf { it.bytes }
    var isWorking by mutableStateOf(false)
    var report by mutableStateOf<Report?>(null)
    /** Space that came back, measured. */
    var freed = 0L
}

/** Everything the screens show. Lives as long as the app, and is changed on the main thread only. */
class Model(private val app: Application) {
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
    private val storage = app.getSystemService(StorageManager::class.java)
    val apps = Apps(app)

    var canReadFiles by mutableStateOf(false)
        private set
    var canReadUsage by mutableStateOf(false)
        private set
    var volumes by mutableStateOf(emptyList<Volume>())
        private set
    var volume by mutableStateOf<Volume?>(null)
        private set
    var total by mutableStateOf(0L)
        private set
    var free by mutableStateOf(0L)
        private set

    var progress by mutableStateOf<Progress?>(null)
        private set
    var problem by mutableStateOf<String?>(null)
        private set
    var tree by mutableStateOf<ScanTree?>(null)
        private set
    /** Counts what was removed from `tree`, which is changed in place. */
    var revision by mutableStateOf(0)
        private set
    var installed by mutableStateOf<List<App>?>(null)
        private set
    var junk by mutableStateOf(emptyList<Junk>())
        private set
    var ticked by mutableStateOf(emptySet<Int>())
    var pile by mutableStateOf(emptyList<Int>())
    var history by mutableStateOf(emptyList<Entry>())
        private set
    var trashSize by mutableStateOf(0L)
        private set
    var plan by mutableStateOf<Plan?>(null)
        private set
    var removal by mutableStateOf<Removal?>(null)

    /** Removes for good instead of moving to the Trash. Off again at every start, and never used for an agent's plan. */
    var isHardcore by mutableStateOf(false)

    private var job: Job? = null
    val trash get() = Trash(Protected(volumes.map { it.path }), app.filesDir.toPath().resolve("journal.jsonl"))

    init {
        refresh()
    }

    /** After a visit to Android's settings, or an app that came or went. */
    fun refresh() {
        val could = canReadFiles
        val measured = canReadUsage
        canReadFiles = Environment.isExternalStorageManager()
        canReadUsage = apps.hasUsageAccess
        volumes = storage.storageVolumes.filter { it.state == Environment.MEDIA_MOUNTED }.mapNotNull { volume ->
            volume.directory?.let { Volume(if (volume.isPrimary) "Phone" else volume.getDescription(app), it.toPath(), volume.isPrimary) }
        }
        if (volumes.none { it.path == volume?.path }) volume = volumes.firstOrNull { it.isPrimary } ?: volumes.firstOrNull()
        measure()
        reloadHistory()
        if (canReadFiles && (!could || tree == null) || canReadUsage != measured && tree != null) scan()
    }

    /** The name the user gave the phone. */
    val deviceName: String get() = Settings.Global.getString(app.contentResolver, Settings.Global.DEVICE_NAME) ?: Build.MODEL

    private fun measure() {
        val stats = app.getSystemService(StorageStatsManager::class.java)
        val place = volume ?: return
        if (place.isPrimary) {
            total = stats.getTotalBytes(StorageManager.UUID_DEFAULT)
            free = stats.getFreeBytes(StorageManager.UUID_DEFAULT)
        } else {
            total = place.path.toFile().totalSpace
            free = place.path.toFile().usableSpace
        }
    }

    fun choose(other: Volume) {
        volume = other
        measure()
        scan()
    }

    fun scan(): Job {
        job?.cancel()
        val place = volume
        progress = Progress(0, 0)
        problem = null
        return scope.launch {
            try {
                if (place == null || !canReadFiles) return@launch
                val (tree, list, found) = withContext(Dispatchers.IO) {
                    val list = apps.all()
                    val tree = ScanTree(place.path.toString(), place.name)
                    var shown = 0L
                    Scanner().scan(place.path, tree, 0, isCancelled = { !isActive }) { files, bytes ->
                        val now = System.nanoTime()
                        if (now - shown > 100_000_000) { shown = now; scope.launch { if (isActive && progress != null) progress = Progress(files, bytes) } }
                    }
                    if (place.isPrimary) tree.addApps(list)
                    tree.finish()
                    Triple(tree, list, Catalog(list.mapTo(HashSet()) { it.id }).find(tree))
                }
                this@Model.tree = tree
                installed = list
                junk = found
                ticked = found.filter { it.rule.safety == Safety.SAFE && it.skipped == null }.mapTo(HashSet()) { it.node }
                pile = emptyList()
                revision = 0
                measure()
                restorePlan(tree)
            } catch (error: java.util.concurrent.ExecutionException) {
                problem = error.cause?.message ?: "Android stopped the scan"
            } finally {
                if (job === coroutineContext[Job]) progress = null
            }
        }.also { job = it }
    }

    /** For an agent: the newest scan, or one made now. */
    suspend fun scanned(): ScanTree? = withContext(Dispatchers.Main) {
        if (progress == null && tree == null) scan()
        job?.join()
        tree
    }

    fun catalog() = Catalog(installed.orEmpty().mapTo(HashSet()) { it.id })

    /** Why this can't go to the Trash; null when it can. */
    fun refusal(node: Int): String? {
        val tree = tree ?: return "Not scanned"
        if (node == 0) return "This is the whole storage"
        if (!tree.isFile(node)) return "Android reports this size. Only Android can change it"
        return trash.refusal(Paths.get(tree.filePath(node)))
    }

    fun item(node: Int, reason: String? = null) = tree!!.let { TrashItem(Paths.get(it.filePath(node)), it.stamp(node), it.size(node), reason) }

    fun toggleInPile(node: Int) {
        val tree = tree ?: return
        if (node in pile) { pile = pile - node; return }
        if (refusal(node) != null) return
        // A folder takes what is in it along.
        pile = pile.filter { node !in tree.path(it) }.let { rest -> if (tree.path(node).any { it in rest }) rest else rest + node }
    }

    /** Null when there is nothing in it. */
    fun removal(nodes: Collection<Int>): Removal? {
        val tree = tree ?: return null
        val outer = nodes.filter { node -> tree.path(node).dropLast(1).none { it in nodes } }.sortedByDescending(tree::size)
        return if (outer.isEmpty()) null else Removal(outer.map { item(it) }, isHardcore)
    }

    fun review(nodes: Collection<Int>) { removal = removal(nodes) }

    /** An agent's plan always goes to the Trash, whatever the mode. */
    fun review(plan: Plan) {
        removal = Removal(plan.chosen.mapNotNull { item -> item.stamp?.let { TrashItem(item.path, it, item.bytes, item.why) } }, isPermanent = false, plan)
    }

    /** The person pressed the button on the sheet. The only way anything is removed. */
    fun confirm(removal: Removal) {
        if (removal.isWorking || removal.report != null) return
        removal.isWorking = true
        scope.launch {
            val before = free
            val report = withContext(Dispatchers.IO) { trash.remove(removal.items, removal.isPermanent, removal.plan?.agent) }
            tree?.let { tree ->
                for (outcome in report.moved) tree.find(outcome.path.toString())?.let(tree::remove)
                junk = junk.filter { !tree.isRemoved(it.node) }
                ticked = ticked.filterTo(HashSet()) { !tree.isRemoved(it) }
                pile = pile.filter { !tree.isRemoved(it) }
                revision = tree.version
            }
            removal.plan?.let { save(it.done(report.outcomes)) }
            measure()
            removal.freed = (free - before).coerceIn(0, removal.bytes)
            removal.report = report
            removal.isWorking = false
            reloadHistory()
            // A scan under way may have counted what is gone now.
            if (progress != null) scan()
        }
    }

    fun reloadHistory() {
        scope.launch {
            val (entries, size) = withContext(Dispatchers.IO) { trash.history() to trash.size() }
            history = entries
            trashSize = size
        }
    }

    /** Runs `onDone` with what could not be put back. */
    fun undo(entries: List<Entry>, onDone: (List<String>) -> Unit) {
        scope.launch {
            val outcomes = withContext(Dispatchers.IO) { trash.undo(entries) }
            reloadHistory()
            scan()
            onDone(outcomes.filter { it.message != null }.map { "${it.path.fileName}: ${it.message}" })
        }
    }

    fun emptyTrash(onDone: (Boolean) -> Unit) {
        scope.launch {
            val isEmpty = withContext(Dispatchers.IO) { trash.empty() }
            measure()
            reloadHistory()
            onDone(isEmpty)
        }
    }

    // The plan an agent sent. Its file is in the app's own folder, where no agent and no other app can write.

    private val planFile = app.filesDir.resolve("plan.json")
    private var request = ""

    /** Throws IllegalArgumentException with what is wrong with it. */
    suspend fun submit(text: String): Plan {
        val tree = scanned() ?: throw IllegalArgumentException("macontrol can't read the phone's files yet. Open the app on the phone and allow it.")
        return withContext(Dispatchers.Main) {
            // What the sheet shows is what its button does, so the plan behind it must stay.
            require(removal?.plan == null) { "The user is deciding on a plan right now. Try again in a minute." }
            val now = System.currentTimeMillis()
            Plan.read(text, now.toString(36), now, tree, catalog(), trash::refusal).also { request = text; save(it) }
        }
    }

    fun save(plan: Plan) {
        this.plan = plan
        planFile.writeText(plan.toJson().put("request", request).toString())
    }

    /** Android may have ended the app while a plan was waiting: it is read again, against the new scan. */
    private fun restorePlan(tree: ScanTree) {
        if (plan != null || !planFile.exists()) return
        try {
            val saved = JSONObject(planFile.readText())
            if (saved.getString("state") != "waiting") return
            request = saved.getString("request")
            plan = Plan.read(request, saved.getString("id"), saved.getLong("created"), tree, catalog(), trash::refusal)
        } catch (_: JSONException) {
        } catch (_: IllegalArgumentException) {
        }
    }

    /** For the agent: the plan as it is now, null when there never was one. */
    fun planText(): String? = if (planFile.exists()) JSONObject(planFile.readText()).apply { remove("request") }.toString(2) else null
}
