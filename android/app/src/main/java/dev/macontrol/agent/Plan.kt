package dev.macontrol.agent

import dev.macontrol.clean.Catalog
import dev.macontrol.clean.Rule
import dev.macontrol.clean.Safety
import dev.macontrol.core.Contents
import dev.macontrol.core.ScanTree
import dev.macontrol.core.Stamp
import dev.macontrol.safety.Outcome
import org.json.JSONArray
import org.json.JSONException
import org.json.JSONObject
import java.nio.file.Path
import java.nio.file.Paths

/**
 * What an agent on a computer prepared and the person holding the phone decides about. There is no way to approve a plan
 * from the computer: an agent can only write one and read what became of it.
 */
class Plan(val id: String, val title: String, val agent: String, val created: Long, val items: List<Item>, val state: State, val problems: List<String>) {
    enum class State { WAITING, DONE, DECLINED }

    /** `hold` says why it can't be ticked. `result` is set once the plan was carried out. */
    class Item(
        val path: Path, val stamp: Stamp, val contents: Contents, val why: String?, val rule: Rule?, val hold: String?, val isTicked: Boolean, val result: String? = null,
    ) {
        val safety get() = rule?.safety ?: Safety.REVIEW
        val bytes get() = contents.bytes
        fun ticked(isTicked: Boolean) = Item(path, stamp, contents, why, rule, hold, isTicked, result)
        fun with(result: String) = Item(path, stamp, contents, why, rule, hold, isTicked, result)
    }

    val chosen get() = items.filter { it.isTicked && it.hold == null }

    fun toggled(path: Path) = copy(items.map { if (it.path == path && it.hold == null) it.ticked(!it.isTicked) else it }, state)
    /** Ticks as they were, by path, for a plan that is read again. */
    fun ticked(before: Map<String, Boolean>) = copy(items.map { if (it.hold == null) it.ticked(before[it.path.toString()] ?: it.isTicked) else it }, state)
    fun declined() = copy(items, State.DECLINED)
    fun done(outcomes: List<Outcome>): Plan {
        val results = outcomes.associateBy { it.path }
        return copy(items.map { item ->
            val outcome = results[item.path]
            item.with(when (outcome?.state) {
                null -> "left out"
                Outcome.State.TRASHED -> "moved to the Trash"
                Outcome.State.DELETED -> "deleted permanently"
                Outcome.State.PARTLY_DELETED -> "partly deleted"
                Outcome.State.NOT_MOVED -> "not moved: ${outcome.message}"
            })
        }, State.DONE)
    }

    private fun copy(items: List<Item>, state: State) = Plan(id, title, agent, created, items, state, problems)

    fun toJson(): JSONObject = JSONObject().put("id", id).put("title", title).put("agent", agent).put("created", created).put("state", state.name.lowercase())
        .put("problems", JSONArray(problems)).put("items", JSONArray(items.map {
            JSONObject().put("path", it.path.toString()).put("bytes", it.bytes).put("why", it.why ?: JSONObject.NULL).put("rule", it.rule?.id ?: JSONObject.NULL)
                .put("safety", it.safety.name.lowercase()).put("ticked", it.isTicked).put("hold", it.hold ?: JSONObject.NULL).put("result", it.result ?: JSONObject.NULL)
        }))

    companion object {
        /**
         * Reads what an agent sent: `{"title", "agent", "items": [{"path", "reason"}], "rules": ["installers"]}`. Sizes, rules
         * and what may move are looked up here; the agent's words about them count for nothing. `home` is the phone's own storage.
         */
        fun read(text: String, id: String, now: Long, tree: ScanTree, home: Path, catalog: Catalog, refusal: (Path) -> String?): Plan {
            val json = try { JSONObject(text) } catch (error: JSONException) { throw IllegalArgumentException("Not a JSON object: ${error.message}") }
            val problems = ArrayList<String>()
            val items = LinkedHashMap<Path, Item>()
            fun add(node: Int, why: String?) {
                val path = Paths.get(tree.filePath(node))
                val rule = catalog.rule(tree, node)
                val hold = refusal(path) ?: (if (!tree.isFile(node)) "Part of an app. Uninstall the app instead" else null) ?: catalog.hold(tree, node)
                items.getOrPut(path) { Item(path, tree.stamp(node), tree.contents(node), why, rule, hold, hold == null && rule?.safety == Safety.SAFE) }
            }
            val named = json.optJSONArray("items") ?: JSONArray()
            for (index in 0 until minOf(named.length(), MOST)) {
                val item = named.optJSONObject(index)
                val path = item?.optString("path") ?: named.optString(index)
                val node = tree.find(real(path, home))
                if (node == null || node == 0) problems.add("Nothing found at ${plain(path, 200)}") else add(node, item?.optString("reason")?.let { plain(it, 300) }?.ifEmpty { null })
            }
            val rules = json.optJSONArray("rules") ?: JSONArray()
            for (index in 0 until rules.length()) {
                val rule = Rule.entries.firstOrNull { it.id == rules.optString(index) }
                if (rule == null) problems.add("No rule is called ${plain(rules.optString(index))}")
                else catalog.find(tree).filter { it.rule == rule && it.skipped == null && rule.safety != Safety.MANUAL }.forEach { add(it.node, null) }
            }
            // A folder takes along what is in it, ticked or not, so that must not stand beside it as a choice of its own.
            val folders = items.values.filter { it.hold == null }.mapTo(HashSet()) { it.path }
            for (path in items.keys.toList()) if (generateSequence(path.parent) { it.parent }.any { it in folders }) {
                items.remove(path)
                problems.add("Left out, because a folder around it is in the plan: $path")
            }
            if (items.isEmpty()) throw IllegalArgumentException((listOf("The plan has nothing in it.") + problems).joinToString(" "))
            return Plan(
                id, plain(json.optString("title").ifBlank { "Plan" }), plain(json.optString("agent").ifBlank { "An agent" }), now,
                items.values.sortedByDescending { it.bytes }, State.WAITING, problems,
            )
        }

        private const val MOST = 2000
        /** One line without tricks: an agent's text must not look like the app's own. */
        private fun plain(text: String, most: Int = 80) =
            text.filter { it.category != CharCategory.FORMAT }.replace(Regex("[\\s\\p{Cntrl}\\u2028\\u2029]+"), " ").trim().let { if (it.length > most) it.take(most).trimEnd() + "…" else it }

        /** `/sdcard` is how a shell calls the phone's own storage, whichever storage macontrol shows. */
        fun real(path: String, home: Path) = path.replace(Regex("^(/sdcard|/storage/self/primary)(?=/|$)"), home.toString())
    }
}
