package dev.macontrol.agent

import android.content.ContentProvider
import android.content.ContentValues
import android.net.Uri
import android.os.Binder
import android.os.ParcelFileDescriptor
import android.os.Process
import dev.macontrol.BuildConfig
import dev.macontrol.Macontrol
import dev.macontrol.Model
import dev.macontrol.core.Flag
import dev.macontrol.core.ScanTree
import kotlinx.coroutines.runBlocking
import org.json.JSONArray
import org.json.JSONObject
import java.io.FileNotFoundException
import java.io.IOException
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

/**
 * How an agent on a computer reaches the app, over a USB cable that the user has allowed:
 *
 *     adb shell content read --uri content://dev.macontrol.agent/clean
 *     adb shell content write --uri content://dev.macontrol.agent/plan < plan.json
 *
 * Everything here reads, except `plan`, which puts a proposal on the phone's screen. Nothing here moves a file and nothing
 * takes an approval: that is a button on the phone (docs/AGENT-ACCESS.md).
 */
class AgentProvider : ContentProvider() {
    private val model: Model get() = (context!!.applicationContext as Macontrol).model
    @Volatile private var arriving = CountDownLatch(0)
    @Volatile private var problem: String? = null

    override fun onCreate() = true

    override fun openFile(uri: Uri, mode: String): ParcelFileDescriptor {
        // Only adb's shell. The manifest asks for a permission that no app from a store can have; this doesn't rely on it.
        if (Binder.getCallingUid() !in setOf(Process.SHELL_UID, Process.ROOT_UID)) throw SecurityException("Only adb may ask macontrol")
        val page = uri.pathSegments.firstOrNull() ?: "help"
        val (reading, writing) = ParcelFileDescriptor.createPipe()
        if ('w' in mode) {
            if (page != "plan") throw FileNotFoundException("Only plan can be written")
            val done = CountDownLatch(1)
            arriving = done
            Thread {
                problem = try {
                    val text = ParcelFileDescriptor.AutoCloseInputStream(reading).use { it.readBytes().decodeToString() }
                    runBlocking { model.submit(text) }
                    null
                } catch (error: IllegalArgumentException) {
                    error.message
                } catch (error: IOException) {
                    error.message
                } finally {
                    done.countDown()
                }
            }.start()
            return writing
        }
        Thread {
            try {
                ParcelFileDescriptor.AutoCloseOutputStream(writing).use { it.write((answer(page, uri).replace("\\/", "/") + "\n").toByteArray()) }
            } catch (_: IOException) {
                // The other end hung up.
            }
        }.start()
        return reading
    }

    private fun answer(page: String, uri: Uri): String {
        fun number(name: String, otherwise: Int, most: Int) = (uri.getQueryParameter(name)?.toIntOrNull() ?: otherwise).coerceIn(0, most)
        if (page == "help") return HELP
        if (page == "status") return JSONObject().put("app", "macontrol for Android").put("version", BuildConfig.VERSION_NAME).put("canReadFiles", model.canReadFiles)
            .put("canReadAppSizes", model.canReadUsage).put("totalBytes", model.total).put("freeBytes", model.free).put("trashBytes", model.trashSize).put("storage", model.volume?.path?.toString()).toString(2)
        if (page == "plan") {
            // The plan that was just written is still being read.
            arriving.await(5, TimeUnit.MINUTES)
            // Said once: after that the plan from before counts, and what the user decides about it.
            return problem?.let { problem = null; failed(it) } ?: model.planText() ?: failed("No plan yet")
        }
        val tree = runBlocking { model.scanned() } ?: return failed("macontrol can't read the phone's files yet. Open the app on the phone and allow it.")
        return when (page) {
            "scan" -> {
                val path = uri.getQueryParameter("path")?.let { Plan.real(it, model.home) } ?: tree.rootPath
                val node = tree.find(path) ?: return failed("Nothing found at $path. macontrol shows ${tree.rootPath} now; the user can choose another storage on the first screen")
                describe(tree, node, number("depth", 1, 5), number("limit", 20, 200)).toString(2)
            }
            "clean" -> JSONArray(model.junk.map { junk ->
                JSONObject().put("path", tree.filePath(junk.node)).put("bytes", tree.size(junk.node)).put("rule", junk.rule.id).put("title", junk.rule.title)
                    .put("safety", junk.rule.safety.name.lowercase()).put("without", junk.rule.note).put("skipped", junk.skipped ?: JSONObject.NULL)
            }).toString(2)
            "apps" -> JSONArray(model.installed.orEmpty().sortedByDescending { it.size }.map {
                JSONObject().put("package", it.id).put("name", it.name).put("preinstalled", it.isSystem).put("enabled", it.isEnabled).put("appBytes", it.code)
                    .put("dataBytes", it.data).put("cacheBytes", it.cache).put("lastUsed", it.used)
            }).toString(2)
            else -> failed("There is no page called $page. Read content://dev.macontrol.agent/help")
        }
    }

    private fun describe(tree: ScanTree, node: Int, depth: Int, limit: Int): JSONObject {
        val json = JSONObject().put("name", tree.name(node)).put("path", tree.filePath(node)).put("bytes", tree.size(node)).put("files", tree.fileCount(node))
        if (tree.has(node, Flag.UNREADABLE)) json.put("note", "Android does not let macontrol look inside")
        if (tree.has(node, Flag.REPORTED)) json.put("note", "A number from Android, not a file")
        val children = tree.sortedChildren(node)
        if (depth > 0 && children.isNotEmpty()) json.put("contents", JSONArray(children.take(limit).map { describe(tree, it, depth - 1, limit) })).put("notListed", maxOf(0, children.size - limit))
        return json
    }

    private fun failed(reason: String) = JSONObject().put("error", reason).toString(2)

    override fun query(uri: Uri, projection: Array<String>?, selection: String?, arguments: Array<String>?, order: String?) = null
    override fun getType(uri: Uri) = "application/json"
    override fun insert(uri: Uri, values: ContentValues?) = null
    override fun update(uri: Uri, values: ContentValues?, selection: String?, arguments: Array<String>?) = 0
    override fun delete(uri: Uri, selection: String?, arguments: Array<String>?) = 0

    private companion object {
        val HELP = """
            macontrol for Android. All answers are JSON. Sizes are in bytes.

            adb shell content read --uri content://dev.macontrol.agent/status
            adb shell content read --uri 'content://dev.macontrol.agent/scan?path=/sdcard/Download&depth=2&limit=20'
            adb shell content read --uri content://dev.macontrol.agent/clean     what the catalog finds
            adb shell content read --uri content://dev.macontrol.agent/apps      installed apps and their sizes
            adb shell content write --uri content://dev.macontrol.agent/plan < plan.json
            adb shell content read --uri content://dev.macontrol.agent/plan      the plan as it is now, and what the user decided
            adb shell am start -n dev.macontrol/.MainActivity                    opens the app; a waiting plan is on the first screen

            plan.json: {"title": "Make room for the update", "agent": "Claude Code",
                        "items": [{"path": "/sdcard/Download/film.mkv", "reason": "You watched it in June."}],
                        "rules": ["installers"]}

            Nothing moves until the user presses the button on the phone. Items go to macontrol's Trash and can be put back.
        """.trimIndent()
    }
}
