// The door between the page and the map code. Sizes are doubles here, because JavaScript has no Long.
import dev.macontrol.core.Flag
import dev.macontrol.core.ScanTree
import dev.macontrol.cosmos.CosmosFall
import dev.macontrol.cosmos.CosmosPicture
import dev.macontrol.cosmos.CosmosZoom
import dev.macontrol.map.LayoutKey
import dev.macontrol.map.MapCamera
import dev.macontrol.map.MapLayout
import dev.macontrol.map.MapPalette
import dev.macontrol.map.MapStyle
import dev.macontrol.map.MapTrip

/** A made-up disk. */
@JsExport
class Disk(name: String) {
    internal val tree = ScanTree("/$name", name)

    fun add(parent: Int, name: String, bytes: Double, isFolder: Boolean) = tree.add(parent, name, bytes.toLong(), if (isFolder) Flag.FOLDER else 0)
    fun finish() { tree.finish() }
    fun name(node: Int) = tree.name(node)
    fun size(node: Int) = tree.size(node).toDouble()
    fun files(node: Int) = tree.fileCount(node)
    fun parent(node: Int) = tree.parent(node)
    fun isFolder(node: Int) = tree.isExpandable(node)
    fun isRemoved(node: Int) = tree.isRemoved(node)
    fun children(node: Int) = tree.sortedChildren(node).toIntArray()
    fun path(node: Int) = tree.path(node).toIntArray()
    fun remove(node: Int) = tree.remove(node)
}

/** A folder drawn in one of the three styles (0 Sunburst, 1 Treemap, 2 Cosmos). */
@JsExport
class View(disk: Disk, val focus: Int, val style: Int, val width: Int, val height: Int) {
    internal val layout = MapLayout.build(disk.tree, LayoutKey(disk.tree.version, focus, MapStyle.entries[style], width, height, 2.0))
    private val picture get() = layout.picture
    val columns = picture?.width ?: 0
    val rows = picture?.height ?: 0
    val scale = picture?.scale?.title ?: ""
    val radius = layout.radius
    val count = layout.elements.size
    val pixels get() = picture!!.colors
    val owners get() = picture!!.owners

    fun element(x: Double, y: Double) = layout.element(x, y) ?: -1
    fun isInCenter(x: Double, y: Double) = layout.isInCenter(x, y)
    fun node(index: Int) = layout.elements[index].node
    fun members(index: Int) = layout.elements[index].members.size
    fun bytes(index: Int) = layout.elements[index].bytes.toDouble()
    fun depth(index: Int) = layout.elements[index].depth
    fun hasInside(index: Int) = !layout.elements[index].children.isEmpty()
    fun color(index: Int, isDark: Boolean) = layout.elements[index].let { MapPalette.color(it.branch, it.depth, isDark) }

    /** Thing, x, y, width, centred, on the thing, height, plate, one line, wraps, size y; -1 where there is none. In pixels of the picture. */
    fun tags() = picture!!.tags.map {
        doubleArrayOf(
            it.thing.toDouble(), it.x, it.y, it.width, if (it.isCentered) 1.0 else 0.0, if (it.isOnThing) 1.0 else 0.0, it.height ?: -1.0,
            if (it.hasPlate) 1.0 else 0.0, if (it.isOneLine) 1.0 else 0.0, if (it.wraps) 1.0 else 0.0, it.sizeY ?: -1.0,
        )
    }.toTypedArray()

    /** Start, end, inner and outer radius of a wedge, or x, y, width and height of a tile. Null when it is out of view. */
    fun place(index: Int) = place(layout, index, null)
}

private fun place(layout: MapLayout, index: Int, camera: MapCamera?): DoubleArray? {
    val element = layout.elements[index]
    if (layout.key.style == MapStyle.SUNBURST) return (camera ?: MapCamera.still(layout)).wedge(element)
    val tile = camera?.tile(element.tile) ?: element.tile
    return doubleArrayOf(tile.x, tile.y, tile.width, tile.height)
}

/** The way from one folder to another, as the app flies it. */
@JsExport
class Flight(private val disk: Disk, private val from: View, private val to: View) {
    private val trip = MapTrip(MapTrip.Position.at(from.focus), to.focus, disk.tree)
    private val views = trip.folders.associateWith { if (it == from.focus) from else if (it == to.focus) to else View(disk, it, to.style, to.width, to.height) }
    private var at: MapTrip.Position = trip.position(0.0)
    private var cameras: Pair<MapCamera, MapCamera>? = null
    private var zoom: CosmosZoom? = null
    private var legs = -1 to -1
    val seconds = trip.duration

    fun move(time: Double) {
        at = trip.position(time)
        val outer = views.getValue(at.outer)
        val inner = views.getValue(at.inner)
        if (to.style != 2) { cameras = MapCamera.between(outer.layout, inner.layout, at.way); return }
        if (legs != at.outer to at.inner) {
            legs = at.outer to at.inner
            zoom = if (outer === inner) null else CosmosZoom(outer.layout.picture!!, inner.layout.picture!!, at.inner)
        }
    }

    val pixels get() = zoom?.frame(at.way) ?: to.pixels
    val outer get() = views.getValue(at.outer)
    val inner get() = views.getValue(at.inner)
    val outerOpacity get() = if (outer === inner) 0.0 else cameras!!.first.opacity
    val innerOpacity get() = if (outer === inner) 1.0 else cameras!!.second.opacity
    fun outerPlace(index: Int) = place(outer.layout, index, cameras!!.first)
    fun innerPlace(index: Int) = place(inner.layout, index, if (outer === inner) null else cameras!!.second)
}

/** The last scene of what was removed between two pictures of the same folder. */
@JsExport
class Scene(disk: Disk, before: View, after: View, seed: Int) {
    private val fall = CosmosFall.between(before.layout.picture!!, after.layout.picture!!, disk.tree, seed)
    val seconds = fall?.seconds ?: 0.0
    val act = fall?.targets?.firstOrNull()?.act?.name ?: ""
    fun frame(time: Double) = fall!!.frame(time)
}
