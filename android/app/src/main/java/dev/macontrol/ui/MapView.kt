package dev.macontrol.ui

import android.graphics.Bitmap
import android.graphics.Typeface
import android.provider.Settings
import android.text.TextPaint
import android.text.TextUtils
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicText
import androidx.compose.foundation.text.TextAutoSize
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.Stable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.runtime.snapshotFlow
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.FilterQuality
import androidx.compose.ui.graphics.Paint
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathFillType
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.clipPath
import androidx.compose.ui.graphics.drawscope.drawIntoCanvas
import androidx.compose.ui.graphics.nativeCanvas
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import dev.macontrol.core.Area
import dev.macontrol.core.ScanTree
import dev.macontrol.core.sizeText
import dev.macontrol.cosmos.CosmosFall
import dev.macontrol.cosmos.CosmosPicture
import dev.macontrol.cosmos.CosmosZoom
import dev.macontrol.cosmos.smallerItems
import dev.macontrol.cosmos.words
import dev.macontrol.map.LayoutKey
import dev.macontrol.map.MapCamera
import dev.macontrol.map.MapElement
import dev.macontrol.map.MapLayout
import dev.macontrol.map.MapPalette
import dev.macontrol.map.MapStyle
import dev.macontrol.map.MapTrip
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.withContext
import kotlin.math.PI
import kotlin.math.max
import kotlin.math.min
import kotlin.random.Random

/** What is picked on the map: a node, or (`node` -1) the smaller items of `parent`. */
data class Pick(val node: Int, val parent: Int) {
    constructor(element: MapElement) : this(element.node, element.parent)
}

/** Which folder of one scan the map shows, and how. */
@Stable
class MapState(style: MapStyle) {
    var style by mutableStateOf(style)
    var focus by mutableIntStateOf(0)
    var pick by mutableStateOf<Pick?>(null)
    internal var layout by mutableStateOf<MapLayout?>(null)
    internal var flight by mutableStateOf<Flight?>(null)
    /** What the map shows while something leaves it. */
    internal var scene by mutableStateOf<IntArray?>(null)
    internal var isSkipped = false

    /** The layout of the folder the map shows, or is flying to. */
    internal val goal get() = flight?.layouts?.get(focus) ?: layout?.takeIf { it.key.focus == focus }

    fun open(node: Int) { focus = node; pick = null }
}

/** The map on its way from one folder to another. */
internal class Flight(val trip: MapTrip, val layouts: Map<Int, MapLayout>, val position: MapTrip.Position) {
    private val outer = layouts.getValue(position.outer)
    private val inner = layouts.getValue(position.inner)
    val still get() = if (position.outer == position.inner || position.way >= 1) inner else if (position.way <= 0) outer else null
    val between get() = Triple(outer, inner, position.way)
}

private class Pixels(val width: Int, val height: Int) {
    private val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
    private val row = IntArray(width * height)
    val image = bitmap.asImageBitmap()

    /** `colors` as 0xRRGGBB, or 0xAARRGGBB when they have their own opacity. */
    fun set(colors: IntArray, isOverlay: Boolean = false): Pixels {
        for (index in row.indices) row[index] = if (isOverlay) colors[index] else colors[index] or (0xFF shl 24)
        bitmap.setPixels(row, 0, width, 0, 0, width, height)
        return this
    }
}

/**
 * The interactive map. In Sunburst and Treemap a tap picks a piece and a second tap goes in; in Cosmos one tap goes into a
 * folder. Holding a finger on anything puts it in the Discard Pile. Every way in or out of a folder is flown.
 */
@Composable
fun MapView(tree: ScanTree, revision: Int, state: MapState, pile: List<Int>, modifier: Modifier = Modifier, isCovered: () -> Boolean = { false }, onHold: (Int) -> Unit) = BoxWithConstraints(modifier) {
    val density = LocalDensity.current
    val context = LocalContext.current
    val haptics = LocalHapticFeedback.current
    val isDark = colors.isDark
    val key = LayoutKey(revision, state.focus, state.style, maxWidth.value.toInt(), maxHeight.value.toInt(), density.density.toDouble())
    val isStill = remember { Settings.Global.getFloat(context.contentResolver, Settings.Global.ANIMATOR_DURATION_SCALE, 1f) == 0f }

    LaunchedEffect(tree, key) {
        val now = state.flight?.position ?: state.layout?.let { MapTrip.Position.at(it.key.focus) }
        val before = state.layout
        if (now == null || before == null || !before.key.isSameView(key) || isStill || now.inner == key.focus && now.way >= 1) {
            val layout = withContext(Dispatchers.Default) { MapLayout.build(tree, key) }
            state.flight = null
            val fall = if (isStill || before?.picture == null || before.key.copy(version = revision) != key) null else layout.picture?.let { withContext(Dispatchers.Default) { CosmosFall.between(before.picture, it, tree, Random.nextInt(65_536)) } }
            if (fall != null) {
                // The sheet that asked still covers the map. The act begins when it is gone.
                state.scene = before!!.picture!!.colors
                state.isSkipped = false
                var seconds = 0.0
                try {
                    snapshotFlow(isCovered).first { !it }
                    delay(300)
                    val start = withFrameNanos { it }
                    while (!state.isSkipped && seconds < fall.seconds) {
                        seconds = withFrameNanos { it - start } / 1e9
                        state.scene = withContext(Dispatchers.Default) { fall.frame(seconds) }
                    }
                } finally {
                    // Scrolled away or on to another folder in the middle of it: it does not begin again.
                    if (seconds > 0) state.layout = layout
                    state.scene = null
                }
            }
            state.layout = layout
            return@LaunchedEffect
        }
        val trip = MapTrip(now, key.focus, tree)
        val known = state.flight?.layouts.orEmpty() + (before.key.focus to before)
        val layouts = withContext(Dispatchers.Default) { trip.folders.associateWith { folder -> known[folder] ?: MapLayout.build(tree, key.copy(focus = folder)) } }
        val start = withFrameNanos { it }
        while (true) {
            val seconds = withFrameNanos { it - start } / 1e9
            state.flight = Flight(trip, layouts, trip.position(seconds))
            if (seconds >= trip.duration) break
        }
        state.layout = layouts.getValue(key.focus)
        state.flight = null
    }

    val layout = state.layout?.takeIf { it.key.style == state.style }
    val flight = state.flight
    // The places for names on the map have a fixed height. The list below the map grows with the text size.
    val text = remember(density) { MapText(density.density * density.fontScale.coerceAtMost(1.15f)) }
    if (layout == null) {
        Box(Modifier.fillMaxSize(), Alignment.Center) { CircularProgressIndicator(Modifier.size(28.dp), strokeWidth = 3.dp) }
        return@BoxWithConstraints
    }
    val taps = Modifier.pointerInput(layout) {
        fun element(at: Offset): MapElement? {
            val x = at.x / size.width * layout.key.width.toDouble()
            val y = at.y / size.height * layout.key.height.toDouble()
            layout.picture?.let { picture -> text.labels(picture, layout, size.width, size.height, state.pick).firstOrNull { at in it.frame }?.let { return layout.elements[it.thing] } }
            return layout.element(x, y)?.let { layout.elements[it] }
        }
        detectTapGestures(
            onLongPress = { at ->
                // On the way to another folder `layout` is still the old one: what is under the finger is not what it says.
                if (state.flight != null || state.scene != null || layout.key.focus != state.focus) return@detectTapGestures
                val element = element(at) ?: return@detectTapGestures
                haptics.performHapticFeedback(HapticFeedbackType.LongPress)
                state.pick = Pick(element)
                if (element.node >= 0) onHold(element.node)
            },
        ) { at ->
            if (state.flight != null) return@detectTapGestures
            if (state.scene != null) { state.isSkipped = true; return@detectTapGestures }
            if (layout.isInCenter(at.x / density.density.toDouble(), at.y / density.density.toDouble())) {
                if (state.focus != 0) state.open(tree.parent(state.focus))
                return@detectTapGestures
            }
            val element = element(at)
            val pick = element?.let(::Pick)
            if (element != null && element.node >= 0 && tree.isExpandable(element.node) && (state.style == MapStyle.COSMOS || pick == state.pick)) state.open(element.node) else state.pick = pick
        }
    }
    val name = tree.name(state.focus)
    // Made out here: inside the block, Compose would keep the size from before a removal.
    val description = "Map of $name, ${sizeText(tree.size(state.focus))}. Everything in it is listed below."
    val described = Modifier.fillMaxSize().semantics { contentDescription = description }

    if (state.style == MapStyle.COSMOS) {
        val clipped = described.clip(RoundedCornerShape(10.dp)).then(taps)
        val zoom = remember(flight?.position?.outer, flight?.position?.inner) {
            flight?.between?.let { (outer, inner) -> if (outer.picture != null && inner.picture != null && outer !== inner) CosmosZoom(outer.picture, inner.picture, inner.key.focus) else null }
        }
        val picture = layout.picture ?: return@BoxWithConstraints
        val moving = remember(picture.width, picture.height) { Pixels(picture.width, picture.height) }
        val still = remember(picture) { Pixels(picture.width, picture.height).set(picture.colors) }
        val marks = remember(picture, state.pick, pile) { marks(picture, layout, state.pick, pile)?.let { Pixels(picture.width, picture.height).set(it, isOverlay = true) } }
        val scene = state.scene
        Canvas(clipped) {
            when {
                flight != null -> {
                    val pixels = flight.still?.picture?.colors ?: zoom?.frame(flight.position.way)
                    if (pixels != null && pixels.size == picture.colors.size) draw(moving.set(pixels))
                }
                scene != null -> draw(moving.set(scene))
                else -> {
                    draw(still)
                    marks?.let { draw(it) }
                    text.draw(this, text.labels(picture, layout, size.width.toInt(), size.height.toInt(), state.pick))
                }
            }
        }
        if (picture.things.isEmpty() && flight == null) Text("Empty folder", Modifier.align(Alignment.Center), Color.White, style = Type.body)
        return@BoxWithConstraints
    }

    val ink = colors.text
    Canvas(described.then(taps)) {
        val between = flight?.takeIf { it.still == null }?.between
        if (between != null) {
            val (outer, inner, way) = between
            val (outerCamera, innerCamera) = MapCamera.between(outer, inner, way)
            fade(outerCamera.opacity) { fills(outer, tree, outerCamera, isDark, text, isMoving = true) }
            fade(innerCamera.opacity) { fills(inner, tree, innerCamera, isDark, text, isMoving = true) }
        } else {
            fills(flight?.still ?: layout, tree, null, isDark, text, isMoving = flight != null)
            if (flight == null) highlights(layout, state.pick, pile, ink)
        }
    }
    if (state.style == MapStyle.SUNBURST && (flight == null || flight.still != null)) Column(
        Modifier.align(Alignment.Center).widthIn(max = (layout.radius * MapLayout.HOLE * 1.7).dp), Arrangement.spacedBy(1.dp), Alignment.CenterHorizontally,
    ) {
        Text(name, color = colors.text, style = Type.small, maxLines = 1, overflow = TextOverflow.Ellipsis)
        // Smaller in a small map: cut off, it would be a number without its unit.
        BasicText(sizeText(tree.size(state.focus)), style = Type.heading.copy(colors.text), maxLines = 1, autoSize = TextAutoSize.StepBased(6.sp, Type.heading.fontSize))
        if (state.focus != 0) Icon(Icons.up, null, Modifier.size(16.dp), colors.quiet)
    }
    if (layout.elements.isEmpty() && flight == null && state.style == MapStyle.TREEMAP) Text("Empty folder", Modifier.align(Alignment.Center), colors.quiet, style = Type.body)
}

private fun DrawScope.draw(pixels: Pixels) =
    drawImage(pixels.image, dstOffset = IntOffset.Zero, dstSize = IntSize(size.width.toInt() + 1, size.height.toInt() + 1), filterQuality = FilterQuality.None)

private fun DrawScope.fade(opacity: Double, content: DrawScope.() -> Unit) {
    if (opacity <= 0) return
    drawIntoCanvas { it.saveLayer(Rect(Offset.Zero, size), Paint().apply { alpha = opacity.toFloat() }) }
    content()
    drawIntoCanvas { it.restore() }
}

// Sunburst and treemap

private fun DrawScope.path(layout: MapLayout, element: MapElement, camera: MapCamera?): Path? {
    if (layout.key.style == MapStyle.TREEMAP) return rect(layout, element, camera)?.let { Path().apply { addRect(it) } }
    val place = (camera ?: MapCamera.still(layout)).wedge(element) ?: return null
    val radius = layout.radius * size.width / layout.key.width
    val inner = (place[2] * radius).toFloat()
    val outer = max(inner, (place[3] * radius - density).toFloat())
    fun circle(radius: Float) = Rect(center, radius)
    if (place[1] - place[0] >= 2 * PI - 1e-9) return Path().apply { addOval(circle(outer)); addOval(circle(inner)); fillType = PathFillType.EvenOdd }
    // Angles run clockwise from 12 o'clock; Android's from 3 o'clock.
    val start = (place[0] * 180 / PI - 90).toFloat()
    val sweep = ((place[1] - place[0]) * 180 / PI).toFloat()
    return Path().apply { arcTo(circle(outer), start, sweep, true); arcTo(circle(inner), start + sweep, -sweep, false); close() }
}

private fun DrawScope.rect(layout: MapLayout, element: MapElement, camera: MapCamera?): Rect? {
    val tile = camera?.tile(element.tile) ?: element.tile
    val scaleX = size.width / layout.key.width
    val scaleY = size.height / layout.key.height
    val rect = Rect((tile.x * scaleX).toFloat(), (tile.y * scaleY).toFloat(), (tile.maxX * scaleX).toFloat(), (tile.maxY * scaleY).toFloat())
    return if (rect.right < 0 || rect.bottom < 0 || rect.left > size.width || rect.top > size.height) null else rect
}

private fun DrawScope.fills(layout: MapLayout, tree: ScanTree, camera: MapCamera?, isDark: Boolean, text: MapText, isMoving: Boolean) {
    val separator = if (isDark) Color(0xFF1E1E20) else Color.White
    for (element in layout.elements) {
        val color = MapPalette.color(element.branch, element.depth, isDark)
        val fill = Color(color or (0xFF shl 24)).copy(alpha = if (element.node < 0) 0.55f else 1f)
        val path = path(layout, element, camera) ?: continue
        drawPath(path, fill)
        drawPath(path, separator, style = Stroke(density * if (layout.key.style == MapStyle.SUNBURST) 1f else 0.75f))
    }
    if (layout.key.style != MapStyle.TREEMAP) return
    for (element in layout.elements) {
        val rect = rect(layout, element, camera) ?: continue
        val isContainer = !element.children.isEmpty()
        // On the way into a folder, the inner map brings the names of what is in it.
        if (isMoving && isContainer && element.depth > 0) continue
        if (rect.width < 40 * density || rect.height < (if (isContainer) MapLayout.HEADER.toFloat() else 22f) * density) continue
        val color = MapPalette.color(element.branch, element.depth, isDark)
        val ink = if (element.node < 0) (if (isDark) Color.White else Color.Black) else if (MapPalette.prefersDarkText(color)) Color.Black.copy(alpha = 0.82f) else Color.White
        text.tile(this, rect, if (element.node < 0) smallerItems(element.members.size) else tree.name(element.node), sizeText(element.bytes), ink, isContainer)
    }
}

private fun DrawScope.highlights(layout: MapLayout, pick: Pick?, pile: List<Int>, ink: Color) {
    for (element in layout.elements) {
        if (element.node < 0 || element.node !in pile) continue
        val path = path(layout, element, null) ?: continue
        drawPath(path, Color.Black.copy(alpha = 0.22f))
        val box = path.getBounds()
        clipPath(path) {
            var x = box.left - box.height
            while (x < box.right) {
                drawLine(Color.White.copy(alpha = 0.45f), Offset(x, box.bottom), Offset(x + box.height, box.top), density)
                x += 7 * density
            }
        }
    }
    layout.elements.firstOrNull { Pick(it) == pick }?.let { element -> path(layout, element, null)?.let { drawPath(it, ink, style = Stroke(2.5f * density)) } }
}

// Cosmos

/** The pile's things in red stripes, and marks around what is picked, as 0xAARRGGBB. Null when there is nothing to mark. */
private fun marks(picture: CosmosPicture, layout: MapLayout, pick: Pick?, pile: List<Int>): IntArray? {
    val chosen = layout.elements.indexOfFirst { Pick(it) == pick }
    val staged = layout.elements.indices.filter { layout.elements[it].node >= 0 && layout.elements[it].node in pile }.toSet()
    if (chosen < 0 && staged.isEmpty()) return null
    fun paint(color: Int, share: Double) = ((share * 255).toInt() shl 24) or color
    val width = picture.width
    val height = picture.height
    val pixels = IntArray(width * height)
    for (y in 0 until height) for (x in 0 until width) {
        val index = y * width + x
        val owner = picture.owners[index].toInt()
        if (owner < 0) continue
        if (owner in staged && !picture.backdrop[index]) pixels[index] = if ((x + y) % 4 < 2) paint(0xff4d4d, 0.62) else paint(0x160506, 0.45)
        if (owner == chosen && picture.hasOutlines && picture.isEdge(x, y)) pixels[index] = paint(0xffffff, 0.8)
    }
    val box = if (chosen >= 0 && !picture.hasOutlines) picture.bounds(chosen) else null
    if (box != null) {
        fun mark(x: Int, y: Int) { if (x in 0 until width && y in 0 until height) pixels[y * width + x] = paint(0xffffff, 0.85) }
        val length = max(2, (min(box[2] - box[0], box[3] - box[1]) * 0.16).toInt())
        for (step in 0..length) for ((x, right) in listOf(box[0] - 1 to 1, box[2] + 1 to -1)) for ((y, down) in listOf(box[1] - 1 to 1, box[3] + 1 to -1)) {
            mark(x + right * step, y)
            mark(x, y + down * step)
        }
    }
    return pixels
}

/** Names on the maps. `unit` is the size of a scaled dp in pixels. */
private class MapText(private val unit: Float) {
    private val name = TextPaint(TextPaint.ANTI_ALIAS_FLAG).apply { textSize = 11 * unit; typeface = Typeface.create(Typeface.DEFAULT, 600, false) }
    private val size = TextPaint(TextPaint.ANTI_ALIAS_FLAG).apply { textSize = 11 * unit; fontFeatureSettings = "tnum" }
    private val letter = 6.5f * unit
    private val line = 15f * unit
    private val rise = 11f * unit

    class Label(val thing: Int, val rows: List<Triple<String, Boolean, Offset>>, val frame: Rect, val isChosen: Boolean, val plate: Float, val tick: Float?)

    private fun fit(text: String, paint: TextPaint, width: Float) = TextUtils.ellipsize(text, paint, width, TextUtils.TruncateAt.END).toString()

    fun tile(scope: DrawScope, rect: Rect, title: String, bytes: String, ink: Color, isContainer: Boolean) = scope.drawIntoCanvas { canvas ->
        val width = rect.width - 10 * scope.density
        val text = fit(title, name, width)
        if (text.length < 2) return@drawIntoCanvas
        name.color = ink.toArgb()
        size.color = ink.copy(alpha = ink.alpha * 0.8f).toArgb()
        val x = rect.left + 5 * scope.density
        val y = rect.top + (if (isContainer) 0.5f else 3f) * scope.density + rise
        canvas.nativeCanvas.drawText(text, x, y, name)
        val across = name.measureText(text)
        if (isContainer && across + 6 * scope.density + size.measureText(bytes) <= width) canvas.nativeCanvas.drawText(bytes, x + across + 6 * scope.density, y, size)
        else if (!isContainer && rect.height >= 38 * unit && size.measureText(bytes) <= width) canvas.nativeCanvas.drawText(bytes, x, y + line, size)
    }

    /** The picked thing's name comes first, then the largest. A name without room is left out. See CosmosLabels.swift. */
    fun labels(picture: CosmosPicture, layout: MapLayout, width: Int, height: Int, pick: Pick?): List<Label> {
        val scaleX = width.toFloat() / picture.width
        val scaleY = height.toFloat() / picture.height
        val chosen = layout.elements.indexOfFirst { Pick(it) == pick }
        val labels = ArrayList<Label>()
        val extra = ArrayList<Label>()
        for (tag in picture.tags.sortedBy { if (it.thing == chosen) -1 else it.thing }) {
            val thing = picture.things[tag.thing]
            val isChosen = tag.thing == chosen
            val bytes = sizeText(thing.bytes)
            val room = tag.width.toFloat() * scaleX
            val high = tag.height?.let { it.toFloat() * scaleY } ?: Float.POSITIVE_INFINITY
            if (tag.isOnThing && !isChosen && (room < 4 * letter || high < line)) continue
            // A name may be wider than its thing, up to a point.
            val least = if (tag.isOnThing || tag.wraps) 0f else min(name.measureText(thing.name), 16 * letter)
            val limit = if (isChosen) 30 * letter else if (tag.wraps) max(room, 3 * letter) else min(max(max(room, least), 3 * letter), if (tag.isOnThing) Float.POSITIVE_INFINITY else 22 * letter)
            val texts = when {
                tag.isOneLine -> listOf(fit(thing.name, name, max(4 * letter, room - name.measureText("  $bytes"))) + "  " + bytes to true)
                tag.wraps && !isChosen -> fold(thing.name, limit).take(3).map { fit(it, name, limit) to true }
                else -> listOf(fit(thing.name, name, limit) to true) + if (isChosen || !tag.isOnThing || high >= 2 * line) listOf(bytes to false) else emptyList()
            }
            val widths = texts.map { (text, isName) -> (if (isName) name else size).measureText(text) }
            val across = widths.max()
            val down = texts.size * line
            val x = (tag.x.toFloat() * scaleX - if (tag.isCentered) across / 2 else 0f).coerceIn(letter, max(letter, width - across - letter))
            val y = (tag.y.toFloat() * scaleY).coerceIn(0f, max(0f, height - down))
            var frame = Rect(x, y, x + across, y + down)
            fun isFree(frame: Rect) = labels.none { it.frame.inflate(letter * 0.5f).overlaps(frame) }
            if (!isFree(frame)) {
                if (!isChosen) continue
                frame = intArrayOf(1, -1, 2, -2, 3, -3, 4, -4).map { frame.translate(0f, it * line) }.firstOrNull { it.top >= 0 && it.bottom <= height && isFree(it) } ?: frame
            }
            val rows = texts.mapIndexed { index, (text, isName) -> Triple(text, isName, Offset(frame.left + if (tag.isCentered) (across - widths[index]) / 2 else 0f, frame.top + index * line)) }
            labels.add(Label(tag.thing, rows, frame, isChosen, if (isChosen) 0.94f else if (tag.hasPlate) 0.7f else 0.55f, tag.tick?.let { it.toFloat() * scaleX }))
            tag.sizeY?.let { top ->
                if (isChosen) return@let
                val wide = size.measureText(bytes)
                val left = (tag.x.toFloat() * scaleX - wide / 2).coerceIn(0f, max(0f, width - wide))
                val place = Rect(left, top.toFloat() * scaleY, left + wide, top.toFloat() * scaleY + line)
                extra.add(Label(tag.thing, listOf(Triple(bytes, false, place.topLeft)), place, false, 0.4f, null))
            }
        }
        return labels + extra
    }

    private fun fold(text: String, width: Float): List<String> {
        val lines = ArrayList<String>()
        var row = ""
        for (word in words(text, keepingSpaces = true)) {
            if (row.isNotEmpty() && name.measureText((row + word).trim()) > width) { lines.add(row.trim()); row = word } else row += word
        }
        return lines + row.trim()
    }

    fun draw(scope: DrawScope, labels: List<Label>) = with(scope) {
        name.color = Color.White.toArgb()
        this@MapText.size.color = Color.White.copy(alpha = 0.88f).toArgb()
        for (label in labels) {
            label.tick?.let { drawLine(Color.White.copy(alpha = 0.4f), Offset(it, label.frame.top + line / 2), Offset(label.frame.left - 5 * density, label.frame.top + line / 2), density) }
            val plate = label.frame.inflate(4 * density).let { Rect(it.left, it.top + 2 * density, it.right, it.bottom - 2 * density) }
            drawRoundRect(if (label.isChosen) Color(0xFF0A6CE0) else Color(0xFF05070D).copy(alpha = label.plate), plate.topLeft, Size(plate.width, plate.height), CornerRadius(5 * density))
            for ((text, isName, at) in label.rows) drawIntoCanvas { it.nativeCanvas.drawText(text, at.x, at.y + rise, if (isName) name else this@MapText.size) }
        }
    }
}
