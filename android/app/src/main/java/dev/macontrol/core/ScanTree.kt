package dev.macontrol.core

/** What a node is, and why its size may need explaining. */
object Flag {
    const val FOLDER = 1
    /** One thing to the user, even with files inside: an app, or everything apps keep to themselves. */
    const val PACKAGE = 2
    /** Android does not let any app list it. Its size is a lower bound. */
    const val UNREADABLE = 4
    /** Moved to the Trash or deleted from inside the app. Kept only until the next scan. */
    const val REMOVED = 8
    /** Not a file: a number that Android reports. It can't be moved. */
    const val REPORTED = 16
}

/**
 * A scanned file tree stored as parallel arrays indexed by node number. No node stores its path: it is rebuilt from the
 * names. Same shape as `ScanTree.swift`.
 */
class ScanTree(val rootPath: String, rootName: String = rootPath.trimEnd('/').substringAfterLast('/')) {
    private val names = ArrayList<String>()
    private var parents = IntArray(64)
    private var firstChild = IntArray(64)
    private var lastChild = IntArray(64)
    private var nextSibling = IntArray(64)
    private var bytes = LongArray(64)
    private var files = IntArray(64)
    private var flags = IntArray(64)
    private var inodes = LongArray(64)
    private var changed = LongArray(64)
    /** Changes with every removal, so that a layout knows it is old. */
    var version = 0
        private set

    val count get() = names.size

    init { add(-1, rootName, 0, Flag.FOLDER) }

    fun add(parent: Int, name: String, size: Long, flag: Int = 0, inode: Long = 0, changed: Long = 0): Int {
        val node = names.size
        if (node == parents.size) {
            val room = node * 2
            parents = parents.copyOf(room); firstChild = firstChild.copyOf(room); lastChild = lastChild.copyOf(room)
            nextSibling = nextSibling.copyOf(room); bytes = bytes.copyOf(room); files = files.copyOf(room); flags = flags.copyOf(room)
            inodes = inodes.copyOf(room); this.changed = this.changed.copyOf(room)
        }
        names.add(name)
        parents[node] = parent; firstChild[node] = -1; lastChild[node] = -1; nextSibling[node] = -1
        bytes[node] = size; flags[node] = flag; inodes[node] = inode; this.changed[node] = changed
        if (parent >= 0) {
            if (lastChild[parent] < 0) firstChild[parent] = node else nextSibling[lastChild[parent]] = node
            lastChild[parent] = node
        }
        return node
    }

    /** Adds every node's bytes to the folders around it. Children always have higher numbers than their parent. */
    fun finish(): ScanTree {
        for (node in count - 1 downTo 1) {
            bytes[parents[node]] += bytes[node]
            files[parents[node]] += if (has(node, Flag.FOLDER)) files[node] else if (has(node, Flag.REPORTED)) 0 else 1
        }
        return this
    }

    fun name(node: Int): String = names[node]
    fun parent(node: Int): Int = parents[node]
    fun size(node: Int): Long = bytes[node]
    fun fileCount(node: Int): Int = files[node]
    fun has(node: Int, flag: Int) = flags[node] and flag != 0
    /** When it last changed, in milliseconds. */
    fun changed(node: Int): Long = changed[node]
    /** What the scan saw. A file or folder that no longer matches it is not removed. */
    fun stamp(node: Int) = Stamp(has(node, Flag.FOLDER), inodes[node], changed[node], if (has(node, Flag.FOLDER)) 0 else bytes[node])
    /** What the scan saw in a folder, without what macontrol removed from it since; for a file, the file itself. */
    fun contents(node: Int): Contents {
        if (!has(node, Flag.FOLDER)) return Contents(1, bytes[node], changed[node])
        var newest = 0L
        val open = ArrayList(listOf(node))
        while (open.isNotEmpty()) for (child in children(open.removeAt(open.lastIndex))) if (has(child, Flag.FOLDER)) open.add(child) else newest = maxOf(newest, changed[child])
        return Contents(files[node], bytes[node], newest)
    }
    fun mark(node: Int, flag: Int) { flags[node] = flags[node] or flag }

    fun children(node: Int): List<Int> {
        val result = ArrayList<Int>()
        var child = firstChild[node]
        while (child >= 0) {
            if (!has(child, Flag.REMOVED)) result.add(child)
            child = nextSibling[child]
        }
        return result
    }

    /** Largest first; ties by name so the order is stable. */
    fun sortedChildren(node: Int): List<Int> =
        // Each size is read once: an agent asks on a thread of its own, and a removal can change them under the sort.
        children(node).map { it to bytes[it] }.sortedWith(compareBy({ -it.second }, { names[it.first] })).map { it.first }

    fun isExpandable(node: Int) = has(node, Flag.FOLDER) && !has(node, Flag.PACKAGE)

    /** From the scan root down to `node`, both included. */
    fun path(node: Int): List<Int> {
        val result = ArrayList<Int>()
        var at = node
        while (at >= 0) { result.add(at); at = parents[at] }
        return result.asReversed()
    }

    fun depth(node: Int): Int {
        var depth = 0
        var at = parents[node]
        while (at >= 0) { depth++; at = parents[at] }
        return depth
    }

    fun isRemoved(node: Int) = path(node).any { has(it, Flag.REMOVED) }

    /** It is a file or folder of its own, not a number that Android reports. */
    fun isFile(node: Int) = path(node).none { has(it, Flag.REPORTED) }

    fun filePath(node: Int): String = path(node).drop(1).joinToString("/", prefix = rootPath.trimEnd('/')) { "/" + names[it] }.replace("//", "/")

    fun find(path: String): Int? {
        val root = rootPath.trimEnd('/')
        if (path != root && !path.startsWith("$root/")) return null
        var node = 0
        for (part in path.removePrefix(root).split('/').filter { it.isNotEmpty() }) node = children(node).firstOrNull { names[it] == part } ?: return null
        return node
    }

    /** `find` for many files at once: goes through each of their folders one time only. Not the "Apps" that Android reports, beside a folder of that name. */
    fun findAll(paths: List<String>): List<Int> = paths.groupBy { it.substringBeforeLast('/') }.flatMap { (folder, inside) ->
        val wanted = inside.mapTo(HashSet()) { it.substringAfterLast('/') }
        find(folder)?.let { children(it).filter { child -> names[child] in wanted && !has(child, Flag.REPORTED) } }.orEmpty()
    }

    /** Takes a node out of the sizes around it. */
    fun remove(node: Int) {
        if (node == 0 || isRemoved(node)) return
        flags[node] = flags[node] or Flag.REMOVED
        val gone = bytes[node]
        val count = if (has(node, Flag.FOLDER)) files[node] else 1
        var at = parents[node]
        while (at >= 0) { bytes[at] -= gone; files[at] -= count; at = parents[at] }
        version++
    }
}
