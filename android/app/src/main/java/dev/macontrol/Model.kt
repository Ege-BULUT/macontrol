package dev.macontrol

import android.app.Application
import android.app.usage.StorageStatsManager
import android.os.Build
import android.os.Environment
import android.os.storage.StorageManager
import android.os.storage.StorageVolume
import android.provider.Settings
import android.util.AtomicFile
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import dev.macontrol.agent.Plan
import dev.macontrol.apps.App
import dev.macontrol.apps.Apps
import dev.macontrol.apps.Recent
import dev.macontrol.apps.Starter
import dev.macontrol.apps.addApps
import dev.macontrol.apps.recent
import dev.macontrol.apps.starters
import dev.macontrol.clean.Catalog
import dev.macontrol.clean.Junk
import dev.macontrol.clean.Safety
import dev.macontrol.core.Contents
import dev.macontrol.core.Copies
import dev.macontrol.core.CopyFinder
import dev.macontrol.core.ScanTree
import dev.macontrol.core.Scanner
import dev.macontrol.safety.Entry
import dev.macontrol.safety.Outcome
import dev.macontrol.safety.Protected
import dev.macontrol.safety.Report
import dev.macontrol.safety.Trash
import dev.macontrol.safety.TrashItem
import dev.macontrol.safety.toRemove
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.CoroutineStart
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import org.json.JSONException
import org.json.JSONObject
import java.io.IOException
import java.nio.file.Files
import java.nio.file.LinkOption.NOFOLLOW_LINKS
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
    /** How many of the items are done. */
    var done by mutableStateOf(0)
    /** The person wants no more of them to go. */
    @Volatile var isStopped = false
    var report by mutableStateOf<Report?>(null)
    /** Space that came back, measured. */
    var freed = 0L

    fun carryOut(trash: Trash, onProgress: (Int) -> Unit) = trash.remove(items, isPermanent, plan?.agent, { isStopped }, onProgress)
}

/** Everything the screens show. Lives as long as the app, and is changed on the main thread only. */
class Model(private val app: Application) {
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
    private val storage = app.getSystemService(StorageManager::class.java)
    val apps = Apps(app)
    val updates = Updates(app, scope)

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
    /** Also the archived ones. */
    private var known = emptySet<String>()
    var junk by mutableStateOf(emptyList<Junk>())
        private set
    var ticked by mutableStateOf(emptySet<Int>())
    var pile by mutableStateOf(emptyList<Int>())
    /** Null until someone looks for them: comparing files takes a while. */
    var copies by mutableStateOf<Copies?>(null)
        private set
    /** How far the search for copies is, in bytes. */
    var comparing by mutableStateOf<Pair<Long, Long>?>(null)
        private set
    var tickedCopies by mutableStateOf(emptySet<Int>())
    var starters by mutableStateOf<List<Starter>?>(null)
        private set
    var recent by mutableStateOf<List<Recent>?>(null)
        private set
    var history by mutableStateOf(emptyList<Entry>())
        private set
    var trashSize by mutableStateOf(0L)
        private set
    var plan by mutableStateOf<Plan?>(null)
        private set
    /** The open sheet. */
    var removal by mutableStateOf<Removal?>(null)
        private set

    /** Removes for good instead of moving to the Trash. Off again at every start, and never used for an agent's plan. */
    var isHardcore by mutableStateOf(false)

    /** What happens to the Trash right now. Both can take a while, and must not be started twice. */
    var isEmptying by mutableStateOf(false)
        private set
    var isUndoing by mutableStateOf(false)
        private set
    val isMoving get() = isEmptying || isUndoing || removal?.isWorking == true

    private var job: Job? = null
    private var copyJob: Job? = null
    val trash get() = Trash(Protected(volumes.map { it.path }), app.filesDir.toPath().resolve("journal.jsonl"))

    init {
        refresh()
        storage.registerStorageVolumeCallback(app.mainExecutor, object : StorageManager.StorageVolumeCallback() {
            override fun onStateChanged(volume: StorageVolume) = refresh()
        })
    }

    /** After a visit to Android's settings, or when a memory card came or went. */
    fun refresh() {
        val could = canReadFiles
        val measured = canReadUsage
        val shown = volume?.path
        canReadFiles = Environment.isExternalStorageManager()
        canReadUsage = apps.hasUsageAccess
        if (canReadFiles) updates.checkWhenDue()
        volumes = storage.storageVolumes.filter { it.state == Environment.MEDIA_MOUNTED }.mapNotNull { volume ->
            volume.directory?.let { Volume(if (volume.isPrimary) "Phone" else volume.getDescription(app), it.toPath(), volume.isPrimary) }
        }
        if (volumes.none { it.path == volume?.path }) volume = volumes.firstOrNull { it.isPrimary } ?: volumes.firstOrNull()
        measure()
        reloadHistory()
        // Android's page of an app may have stopped it.
        scope.launch {
            val (starting, opened) = withContext(Dispatchers.IO) { apps.starters() to apps.recent() }
            starters = starting
            recent = opened
        }
        val isScanning = progress != null
        if (volume?.path != shown || (!could || tree == null) && !isScanning || canReadUsage != measured) scan()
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

    fun scan() {
        val place = volume ?: return
        if (!canReadFiles) return
        job?.cancel()
        progress = Progress(0, 0)
        // They are numbers in the tree that goes now.
        stopComparing()
        copies = null
        tickedCopies = emptySet()
        problem = null
        // Started once `job` is set: up to its first wait it runs right here.
        val next = scope.launch(start = CoroutineStart.LAZY) {
            try {
                val (tree, list, found) = withContext(Dispatchers.IO) {
                    val list = apps.all()
                    val ids = apps.ids()
                    val tree = ScanTree(place.path.toString(), place.name)
                    var shown = 0L
                    Scanner().scan(place.path, tree, 0, isCancelled = { !isActive }) { files, bytes ->
                        val now = System.nanoTime()
                        if (now - shown > 100_000_000) { shown = now; scope.launch { if (isActive && progress != null) progress = Progress(files, bytes) } }
                    }
                    if (place.isPrimary) tree.addApps(list)
                    tree.finish()
                    known = ids
                    Triple(tree, list, Catalog(ids).find(tree))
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
        }
        job = next
        next.start()
    }

    /** For an agent: the newest scan, or one made now. */
    suspend fun scanned(): ScanTree? = withContext(Dispatchers.Main) {
        if (progress == null && tree == null) scan()
        // Another scan may take its place while this waits.
        while (progress != null) job?.join()
        tree
    }

    /** Reads files, so it starts only when asked to. */
    fun findCopies() {
        val tree = tree ?: return
        if (progress != null) return
        stopComparing()
        copies = null
        tickedCopies = emptySet()
        comparing = 0L to 0L
        copyJob = scope.launch {
            val search = coroutineContext[Job]!!
            val found = withContext(Dispatchers.IO) { CopyFinder(tree) { !search.isActive }.find { done, of -> scope.launch { if (search.isActive && comparing != null) comparing = done to of } } }
            // Something may have gone to the Trash meanwhile.
            copies = found.left()
            comparing = null
        }
    }

    fun stopComparing() {
        copyJob?.cancel()
        comparing = null
    }

    fun removalOfCopies(): Removal? {
        val items = copies?.toRemove(tickedCopies).orEmpty()
        return if (items.isEmpty()) null else Removal(items, isHardcore)
    }

    private fun catalog() = Catalog(known)

    /** The phone's own storage, also while a memory card is shown. */
    val home: Path get() = volumes.firstOrNull { it.isPrimary }?.path ?: Environment.getExternalStorageDirectory().toPath()

    /** What Android deletes together with an app, on every storage. */
    suspend fun media(id: String): Long = withContext(Dispatchers.IO) { volumes.sumOf { Contents.of(it.path.resolve("Android/media/$id")).bytes } }

    /** Why this can't go to the Trash; null when it can. */
    fun refusal(node: Int): String? {
        val tree = tree ?: return "Not scanned"
        if (node == 0) return "This is the whole storage"
        if (!tree.isFile(node)) return "Android reports this size. Only Android can change it"
        return trash.refusal(Paths.get(tree.filePath(node)))
    }

    fun toggleInPile(node: Int) {
        val tree = tree ?: return
        if (node in pile) { pile = pile - node; return }
        if (refusal(node) != null) return
        // A folder takes what is in it along.
        pile = pile.filter { node !in tree.path(it) }.let { rest -> if (tree.path(node).any { it in rest }) rest else rest + node }
    }

    /** Null when there is nothing in it. `isJunk`: they are Clean's, which may have come into use since the scan. */
    fun removal(nodes: Collection<Int>, isJunk: Boolean = false): Removal? {
        val tree = tree ?: return null
        val idle = if (isJunk) junk.associate { it.node to it.rule.idle } else emptyMap()
        val outer = nodes.filter { node -> tree.path(node).dropLast(1).none { it in nodes } }.sortedByDescending(tree::size)
        return if (outer.isEmpty()) null else Removal(outer.map { TrashItem(Paths.get(tree.filePath(it)), tree.stamp(it), tree.contents(it), idle = idle[it] ?: 0) }, isHardcore)
    }

    /** Opens the sheet, or closes it with null. It stays open while its files are on the way. */
    fun show(removal: Removal?) { if (this.removal?.isWorking != true) this.removal = removal }

    /** An agent's plan always goes to the Trash, whatever the mode. */
    fun review(plan: Plan) {
        show(Removal(plan.chosen.map { TrashItem(it.path, it.stamp, it.contents, it.why, it.rule?.idle ?: 0) }, isPermanent = false, plan))
    }

    /** The person pressed the button on the sheet. The only way anything is removed. */
    fun confirm(removal: Removal) {
        // Two fingers can press both buttons before the sheet is gone. After Cancel, the other one means nothing.
        if (removal !== this.removal || removal.isWorking || removal.report != null) return
        removal.isWorking = true
        scope.launch {
            measure()
            val before = free
            val report = withContext(Dispatchers.IO) { 
                var shown = 0L
                removal.carryOut(trash) { done ->
                    val now = System.nanoTime()
                    if (now - shown > 100_000_000) { shown = now; scope.launch { removal.done = done } }
                }
            }
            val known = tree
            known?.let { tree ->
                val gone = withContext(Dispatchers.IO) {
                    // Also what others took away, the item itself or the copy that was to stay: nothing may go on showing it.
                    val away = removal.items.filterIndexed { index, _ -> report.outcomes[index].state == Outcome.State.NOT_MOVED }.flatMap { listOfNotNull(it.path, it.copy) }.filter { Files.notExists(it, NOFOLLOW_LINKS) }
                    tree.findAll((report.moved.map { it.path } + away).map { it.toString() })
                }
                // A scan that ended meanwhile: the lists are of its tree now, and the scan below replaces them again.
                if (this@Model.tree !== tree) return@let
                gone.forEach(tree::remove)
                junk = junk.filter { !tree.isRemoved(it.node) }
                ticked = ticked.filterTo(HashSet()) { !tree.isRemoved(it) }
                pile = pile.filter { !tree.isRemoved(it) }
                copies = copies?.left()
                // Only what can still go: a group may have lost the file that was to stay.
                tickedCopies = copies?.chosen(tickedCopies).orEmpty().mapTo(HashSet()) { it.first }
                revision = tree.version
            }
            removal.plan?.let { save(it.done(report.outcomes)) }
            measure()
            removal.freed = (free - before).coerceIn(0, removal.bytes)
            removal.report = report
            removal.isWorking = false
            reloadHistory()
            // A scan under way may have counted what is gone now.
            if (progress != null || tree !== known) scan()
        }
    }

    fun reloadHistory() {
        scope.launch {
            val (entries, size) = withContext(Dispatchers.IO) { trash.history().onEach { it.shown } to trash.size() }
            history = entries
            trashSize = size
        }
    }

    /** Runs `onDone` with what could not be put back. */
    fun undo(entries: List<Entry>, onDone: (List<String>) -> Unit) {
        if (isEmptying || isUndoing) return
        isUndoing = true
        scope.launch {
            val outcomes = withContext(Dispatchers.IO) { trash.undo(entries) }
            isUndoing = false
            reloadHistory()
            scan()
            onDone(outcomes.filter { it.message != null }.map { "Not put back: ${it.path.fileName}: ${it.message}" })
        }
    }

    fun emptyTrash(onDone: (Boolean) -> Unit) {
        if (isEmptying || isUndoing) return
        isEmptying = true
        scope.launch {
            val isEmpty = withContext(Dispatchers.IO) { trash.empty() }
            isEmptying = false
            measure()
            reloadHistory()
            onDone(isEmpty)
        }
    }

    // The plan an agent sent. Its file is in the app's own folder, where no agent and no other app can write.

    private val planFile = AtomicFile(app.filesDir.resolve("plan.json"))
    private var request = ""

    /** Throws IllegalArgumentException with what is wrong with it. */
    suspend fun submit(text: String): Plan {
        val tree = scanned() ?: throw IllegalArgumentException("macontrol can't read the phone's files yet. Open the app on the phone and allow it.")
        return withContext(Dispatchers.Main) {
            // What the sheet shows is what its button does, so the plan behind it must stay.
            require(removal?.plan == null) { "The user is deciding on a plan right now. Try again in a minute." }
            val now = System.currentTimeMillis()
            Plan.read(text, now.toString(36), now, tree, home, catalog(), trash::refusal).also { request = text; save(it) }
        }
    }

    fun save(plan: Plan) {
        this.plan = plan
        // On a full phone the agent reads the plan as it was before. The one on the screen counts.
        val file = try { planFile.startWrite() } catch (_: IOException) { return }
        try {
            file.write(plan.toJson().put("request", request).toString().toByteArray())
            planFile.finishWrite(file)
        } catch (_: IOException) {
            planFile.failWrite(file)
        }
    }

    /** Android may have ended the app while a plan was waiting: it is read again, against the new scan. */
    private fun restorePlan(tree: ScanTree) {
        if (plan != null) return
        try {
            val saved = saved() ?: return
            if (saved.getString("state") != "waiting") return
            request = saved.getString("request")
            val items = saved.getJSONArray("items")
            val ticks = (0 until items.length()).map(items::getJSONObject).associate { it.getString("path") to it.getBoolean("ticked") }
            plan = Plan.read(request, saved.getString("id"), saved.getLong("created"), tree, home, catalog(), trash::refusal).ticked(ticks)
        } catch (_: JSONException) {
        } catch (_: IllegalArgumentException) {
        }
    }

    /** For the agent: the plan as it is now, null when there never was one. */
    fun planText(): String? = saved()?.apply { remove("request") }?.toString(2)

    private fun saved(): JSONObject? = try { JSONObject(planFile.readFully().decodeToString()) } catch (_: IOException) { null } catch (_: JSONException) { null }

    /** The person closed the app. On some phones it stays in memory, but hardcore mode must not. */
    fun closed() {
        isHardcore = false
        updates.closed()
        stopComparing()
        show(null)
    }
}
