package dev.macontrol.ui

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import dev.macontrol.Model
import dev.macontrol.apps.app
import dev.macontrol.core.Flag
import dev.macontrol.core.ScanTree
import dev.macontrol.core.countText
import dev.macontrol.core.sizeText
import dev.macontrol.map.MapPalette
import dev.macontrol.map.MapStyle
import java.util.Locale

@Composable
fun MapScreen(model: Model, map: MapState, actions: Actions, isWide: Boolean) = BoxWithConstraints(Modifier.fillMaxSize()) {
    val tree = model.tree
    if (tree == null || model.progress != null) return@BoxWithConstraints Waiting(model, "Scan to see what takes up space.")
    if (tree.isRemoved(map.focus)) map.open(0)
    BackHandler(map.focus != 0) { map.open(tree.parent(map.focus)) }

    // Measured without the Discard Pile's bar: the map must not change its shape under the finger when the bar appears.
    val high = minOf(if (map.style == MapStyle.SUNBURST) maxWidth else maxWidth * 1.06f, (maxHeight - 140.dp) * 0.72f).coerceAtLeast(220.dp)
    val children = remember(tree, model.revision, map.focus) { tree.sortedChildren(map.focus) }
    // The colours of the map, so that the list can be read as its legend.
    val slots = map.goal?.let { layout -> layout.topLevel.associate { layout.elements[it].node to layout.elements[it].branch } }.orEmpty()
    val list = rememberLazyListState()
    LaunchedEffect(map.focus) { list.scrollToItem(0) }
    // In half a screen the list beside the map would have no room for its names.
    val isBeside = isWide && maxWidth >= 500.dp
    // A thing leaves Cosmos when half of the map can be seen again: not under the sheet, not scrolled away.
    fun isCovered() = model.removal != null || !isBeside && list.layoutInfo.run {
        visibleItemsInfo.none { it.key == "map" && minOf(it.offset + it.size, viewportEndOffset) - maxOf(it.offset, viewportStartOffset) >= it.size / 2 }
    }
    val picture = @Composable { modifier: Modifier -> MapView(tree, model.revision, map, model.pile, modifier, ::isCovered) { model.toggleInPile(it) } }
    val contents = @Composable { modifier: Modifier ->
        LazyColumn(modifier, list) {
            if (isWide) item("header") { Header(tree, map) }
            if (!isBeside) item("map") { picture(Modifier.fillMaxWidth().padding(horizontal = if (map.style == MapStyle.SUNBURST) 4.dp else 12.dp).height(high)) }
            item("picked") { Picked(model, tree, map, actions) }
            item("contents") { SectionTitle("Contents", countText(children.size)) }
            items(children, { it }) { child -> ContentRow(model, tree, map, child, slots[child] ?: -1) }
            if (tree.has(map.focus, Flag.UNREADABLE)) item("closed") { Note("Android does not let any app look in here.", Icons.lock, modifier = Modifier.padding(horizontal = EDGE, vertical = 12.dp)) }
        }
    }
    if (isBeside) Row {
        picture(Modifier.weight(1f).fillMaxHeight().padding(start = 12.dp, bottom = 12.dp))
        Column(Modifier.weight(1f)) {
            contents(Modifier.weight(1f))
            if (model.pile.isNotEmpty()) PileBar(model, tree)
        }
    } else Column {
        if (!isWide) Header(tree, map)
        contents(Modifier.weight(1f))
        if (model.pile.isNotEmpty()) PileBar(model, tree)
    }
}

@Composable
private fun Header(tree: ScanTree, map: MapState) = Column(Modifier.fillMaxWidth().padding(bottom = 8.dp)) {
    val path = tree.path(map.focus)
    val scroll = rememberScrollState()
    LaunchedEffect(map.focus) { scroll.animateScrollTo(scroll.maxValue) }
    // The same height in every folder, so that the map stays in its place and can fly.
    Row(Modifier.fillMaxWidth().padding(start = if (path.size > 1) 4.dp else EDGE - 6.dp).heightIn(min = 48.dp), verticalAlignment = Alignment.CenterVertically) {
        if (path.size > 1) ToolButton(Icons.up, "Up to ${tree.name(tree.parent(map.focus))}") { map.open(tree.parent(map.focus)) }
        Row(Modifier.horizontalScroll(scroll), verticalAlignment = Alignment.CenterVertically) {
            for (node in path.dropLast(1)) {
                Text(tree.name(node), Modifier.clickable { map.open(node) }.padding(horizontal = 6.dp, vertical = 13.dp), colors.link, style = Type.body, maxLines = 1)
                Icon(Icons.forward, null, Modifier.size(12.dp), colors.quiet)
            }
            Text(tree.name(map.focus), Modifier.padding(horizontal = 6.dp).semantics { heading() }, colors.text, style = Type.heading, maxLines = 1)
        }
    }
    Row(Modifier.padding(horizontal = EDGE).padding(bottom = 10.dp), Arrangement.spacedBy(10.dp)) {
        Quiet(sizeText(tree.size(map.focus)) + if (tree.has(map.focus, Flag.REPORTED)) " · counted by Android" else " · ${countText(tree.fileCount(map.focus), "file")}", isOneLine = true)
        val scale = map.goal?.picture?.scale
        if (map.style == MapStyle.COSMOS && scale != null) Text(scale.title, color = colors.link, style = Type.small, maxLines = 1)
    }
    Choice(MapStyle.entries, map.style, { it.title }, Modifier.padding(horizontal = EDGE)) { map.style = it }
}

/** What is picked on the map, and what can be done with it. */
@Composable
private fun Picked(model: Model, tree: ScanTree, map: MapState, actions: Actions) {
    val pick = map.pick?.takeIf { it.node < 0 || !tree.isRemoved(it.node) }
    if (pick == null) return Quiet(
        if (map.style == MapStyle.COSMOS) "Tap a place to go in. Hold it to put it in the Discard Pile." else "Tap a piece to see what it is, and again to go in. Hold it to put it in the Discard Pile.",
        Modifier.padding(horizontal = EDGE, vertical = 10.dp),
    )
    Card(Modifier.padding(horizontal = 12.dp, vertical = 8.dp)) {
        if (pick.node < 0) {
            Text("Smaller items in ${tree.name(pick.parent)}", color = colors.text, style = Type.heading)
            Quiet("Too small to draw one by one. The list below has them all.")
            if (pick.parent != map.focus) LinkButton("Open ${tree.name(pick.parent)}") { map.open(pick.parent) }
            return@Card
        }
        // Sizes change in place when something is removed.
        model.revision
        val node = pick.node
        Row(horizontalArrangement = Arrangement.spacedBy(12.dp), verticalAlignment = Alignment.CenterVertically) {
            Icon(icon(tree, node), null, Modifier.size(28.dp), colors.accent)
            Column(Modifier.weight(1f)) {
                Text(tree.name(node), color = colors.text, style = Type.heading, maxLines = 2, overflow = TextOverflow.MiddleEllipsis)
                Quiet(if (tree.isFile(node)) tree.filePath(node) else "Reported by Android")
            }
        }
        Row(Modifier.padding(top = 8.dp), Arrangement.spacedBy(8.dp)) {
            Text(sizeText(tree.size(node)), Modifier.alignByBaseline(), colors.text, style = Type.title)
            val whole = tree.size(tree.parent(node))
            if (whole > 0) Quiet(String.format(Locale.ROOT, "%.1f%% of %s", tree.size(node) * 100.0 / whole, tree.name(tree.parent(node))), Modifier.alignByBaseline(), isOneLine = true)
        }
        val refusal = model.refusal(node)
        if (refusal != null) Note(refusal, Icons.lock, modifier = Modifier.padding(top = 4.dp))
        Row(Modifier.padding(top = 12.dp), Arrangement.spacedBy(8.dp)) {
            if (tree.isExpandable(node)) SideButton("Open") { map.open(node) } else if (tree.isFile(node)) SideButton("View") { actions.view(tree.filePath(node)) }
            if (refusal == null) MainButton(if (node in model.pile) "Take Out of Pile" else "Add to Discard Pile", Modifier.weight(1f)) { model.toggleInPile(node) }
            val app = if (tree.isFile(node)) null else tree.app(node, model.installed.orEmpty())
            if (app != null) MainButton("Show App", Modifier.weight(1f)) { actions.showApp(app.id) }
        }
    }
}

@Composable
private fun ContentRow(model: Model, tree: ScanTree, map: MapState, node: Int, slot: Int) {
    model.revision
    val isPicked = map.pick?.node == node
    Column(Modifier.background(if (isPicked) colors.accent.copy(alpha = 0.10f) else Color.Transparent)) {
        ItemRow(
            tree.name(node), if (tree.has(node, Flag.UNREADABLE)) "Closed by Android" else if (tree.has(node, Flag.FOLDER) && !tree.has(node, Flag.REPORTED)) countText(tree.fileCount(node), "file") else null, tree.size(node),
            onClick = { if (tree.isExpandable(node)) map.open(node) else map.pick = Pick(node, map.focus) },
            leading = {
                Box(Modifier.size(9.dp).clip(CircleShape).background(Color(MapPalette.color(slot, 0, colors.isDark) or (0xFF shl 24))))
                Icon(icon(tree, node), null, Modifier.size(22.dp), colors.quiet)
            },
            trailing = {
                val isStaged = node in model.pile
                if (model.refusal(node) == null) ToolButton(if (isStaged) Icons.check else Icons.plus, (if (isStaged) "Take out of the Discard Pile: " else "Add to Discard Pile: ") + tree.name(node), colors.link) { model.toggleInPile(node) }
                else Box(Modifier.size(48.dp))
            },
        )
        Line(inset = true)
    }
}

fun icon(tree: ScanTree, node: Int) = if (tree.has(node, Flag.REPORTED)) Icons.apps else if (tree.has(node, Flag.FOLDER)) Icons.folder else Icons.file

@Composable
private fun PileBar(model: Model, tree: ScanTree) = BoxWithConstraints(
    Modifier.fillMaxWidth().background(colors.bar).padding(start = EDGE, end = 10.dp).heightIn(min = 64.dp), Alignment.CenterStart,
) {
    @Composable
    fun Buttons() {
        LinkButton("Clear") { model.pile = emptyList() }
        MainButton("Review…", isDanger = model.isHardcore) { model.show(model.removal(model.pile)) }
    }
    // In half a screen, or with large text, the buttons would be squeezed until their words are gone.
    val isNarrow = maxWidth < 330.dp * LocalDensity.current.fontScale
    Column {
        Row(Modifier.padding(top = if (isNarrow) 8.dp else 0.dp), Arrangement.spacedBy(12.dp), Alignment.CenterVertically) {
            Icon(Icons.trash, null, Modifier.size(24.dp), colors.accent)
            Column(Modifier.weight(1f)) {
                Text("Discard Pile", color = colors.text, style = Type.strong)
                Quiet("${countText(model.pile.size)} · ${sizeText(model.pile.sumOf(tree::size))}", isOneLine = true)
            }
            if (!isNarrow) Buttons()
        }
        // One below the other where even the two have no room, beside the map of a phone in split screen.
        if (isNarrow) FlowRow(Modifier.fillMaxWidth().padding(bottom = 6.dp), Arrangement.spacedBy(12.dp, Alignment.End)) { Buttons() }
    }
}
