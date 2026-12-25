package dev.macontrol.ui

import android.os.SystemClock
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import dev.macontrol.clean.Safety
import dev.macontrol.core.sizeText

val EDGE = 18.dp

@Composable
fun Card(modifier: Modifier = Modifier, padding: PaddingValues = PaddingValues(18.dp), content: @Composable ColumnScope.() -> Unit) = Surface(
    modifier.fillMaxWidth(), RoundedCornerShape(12.dp), color = colors.card, border = BorderStroke(1.dp, colors.line),
) { Column(Modifier.padding(padding), content = content) }

/**
 * For a button that comes up where another one was tapped: "Delete Permanently" where "Review…" was, on a small phone held
 * sideways, and "Stop" and "Done" where the answer was. The second half of a double tap is none of them.
 */
@Composable
fun onceSeen(act: () -> Unit): () -> Unit {
    val since = remember { SystemClock.uptimeMillis() }
    return { if (SystemClock.uptimeMillis() - since > 400) act() }
}

/** The one button that matters on a screen; red when what it does can't be undone. */
@Composable
fun MainButton(text: String, modifier: Modifier = Modifier, isDanger: Boolean = false, isEnabled: Boolean = true, onClick: () -> Unit) = Button(
    onClick, modifier.heightIn(min = 48.dp), isEnabled, RoundedCornerShape(10.dp),
    ButtonDefaults.buttonColors(if (isDanger) colors.danger else colors.accent, Color.White, colors.field, colors.quiet),
) { Text(text, style = Type.strong) }

@Composable
fun SideButton(text: String, modifier: Modifier = Modifier, isEnabled: Boolean = true, onClick: () -> Unit) = Button(
    onClick, modifier.heightIn(min = 48.dp), isEnabled, RoundedCornerShape(10.dp), ButtonDefaults.buttonColors(colors.field, colors.text, colors.field, colors.quiet),
) { Text(text, style = Type.strong) }

@Composable
fun LinkButton(text: String, modifier: Modifier = Modifier, onClick: () -> Unit) =
    TextButton(onClick, modifier, contentPadding = PaddingValues(horizontal = 8.dp)) { Text(text, style = Type.strong, color = colors.link) }

@Composable
fun ToolButton(icon: ImageVector, label: String, tint: Color = colors.text, isEnabled: Boolean = true, onClick: () -> Unit) =
    IconButton(onClick, enabled = isEnabled) { Icon(icon, label, tint = if (isEnabled) tint else colors.quiet.copy(alpha = 0.5f)) }

@Composable
fun Quiet(text: String, modifier: Modifier = Modifier, isOneLine: Boolean = false) =
    Text(text, modifier, colors.quiet, style = Type.small, maxLines = if (isOneLine) 1 else Int.MAX_VALUE, overflow = TextOverflow.MiddleEllipsis)

/** An icon with a sentence that explains or warns. */
@Composable
fun Note(text: String, icon: ImageVector = Icons.info, tint: Color = colors.quiet, modifier: Modifier = Modifier) = Row(modifier, Arrangement.spacedBy(7.dp)) {
    Icon(icon, null, Modifier.padding(top = 1.dp).size(16.dp), tint)
    Text(text, color = tint, style = Type.small)
}

@Composable
fun SafetyBadge(safety: Safety) {
    val tint = when (safety) { Safety.SAFE -> colors.safe; Safety.REVIEW -> colors.review; Safety.MANUAL -> colors.quiet }
    Text(safety.title, Modifier.clip(RoundedCornerShape(6.dp)).background(tint.copy(alpha = 0.13f)).padding(horizontal = 7.dp, vertical = 1.dp), tint, style = Type.small)
}

@Composable
fun CheckMark(isOn: Boolean, isEnabled: Boolean = true) = Box(
    Modifier.size(22.dp).clip(RoundedCornerShape(6.dp)).background(if (isOn) colors.accent else colors.quiet.copy(alpha = if (isEnabled) 0.30f else 0.12f)), Alignment.Center,
) { if (isOn) Icon(Icons.check, null, Modifier.size(17.dp), Color.White) }

@Composable
fun SectionTitle(text: String, detail: String? = null, modifier: Modifier = Modifier, trailing: @Composable RowScope.() -> Unit = {}) =
    Row(modifier.fillMaxWidth().padding(horizontal = EDGE).heightIn(min = 48.dp), Arrangement.spacedBy(8.dp), Alignment.CenterVertically) {
        Text(text, Modifier.semantics { heading() }, colors.text, style = Type.heading)
        if (detail != null) Quiet(detail, Modifier.weight(1f), isOneLine = true) else Box(Modifier.weight(1f))
        trailing()
    }

@Composable
fun Line(inset: Boolean = false) = HorizontalDivider(Modifier.padding(start = if (inset) 58.dp else 0.dp), color = colors.line)

/** One of a few choices, side by side. Four have no room for large text in one row, so then they take two. */
@Composable
fun <T> Choice(options: List<T>, chosen: T, title: (T) -> String, modifier: Modifier = Modifier, onChoose: (T) -> Unit) = Column(
    modifier.fillMaxWidth().clip(RoundedCornerShape(10.dp)).background(colors.field).padding(3.dp).selectableGroup(),
) {
    val isSplit = options.size > 3 && LocalDensity.current.fontScale > 1.15f
    for (row in options.chunked(if (isSplit) 2 else options.size)) Row { for (option in row) {
        val isChosen = option == chosen
        Box(
            Modifier.weight(1f).clip(RoundedCornerShape(8.dp)).background(if (isChosen) (if (colors.isDark) Color(0xFF606066) else Color.White) else Color.Transparent)
                .selectable(isChosen, role = Role.Tab) { onChoose(option) }.heightIn(min = if (isSplit) 48.dp else 42.dp).padding(horizontal = 4.dp),
            Alignment.Center,
        ) { Text(title(option), color = colors.text, style = if (isChosen) Type.strong else Type.body, textAlign = TextAlign.Center, maxLines = 1, overflow = TextOverflow.Ellipsis) }
    } }
}

@Composable
fun SearchField(text: String, prompt: String, modifier: Modifier = Modifier, onChange: (String) -> Unit) = BasicTextField(
    text, onChange, modifier.fillMaxWidth(), singleLine = true, textStyle = Type.body.copy(colors.text), cursorBrush = SolidColor(colors.accent),
    decorationBox = { field ->
        Row(Modifier.clip(RoundedCornerShape(10.dp)).background(colors.field).heightIn(min = 48.dp).padding(start = 12.dp), Arrangement.spacedBy(9.dp), Alignment.CenterVertically) {
            Icon(Icons.search, null, Modifier.size(20.dp), colors.quiet)
            Box(Modifier.weight(1f)) {
                if (text.isEmpty()) Text(prompt, color = colors.quiet, style = Type.body)
                field()
            }
            if (text.isNotEmpty()) ToolButton(Icons.close, "Clear the search", colors.quiet) { onChange("") }
        }
    },
)

/** A bar that shows a share of something. */
@Composable
fun ShareBar(share: Double, modifier: Modifier = Modifier, color: Color = colors.accent, height: Int = 4) = Box(modifier.fillMaxWidth().height(height.dp).clip(CircleShape).background(colors.quiet.copy(alpha = 0.22f))) {
    if (share > 0) Box(Modifier.fillMaxWidth(share.coerceIn(0.004, 1.0).toFloat()).height(height.dp).clip(CircleShape).background(color))
}

/** On a phone held sideways, what is under the parts of a page may not fit. */
@Composable
fun Scrolling(content: @Composable ColumnScope.() -> Unit) = Column(Modifier.fillMaxWidth().verticalScroll(rememberScrollState()), content = content)

/** The full page when there is nothing to list: what is so, and what to do about it. */
@Composable
fun Empty(icon: ImageVector, title: String, text: String, button: String? = null, onClick: () -> Unit = {}) = Column(
    Modifier.fillMaxWidth().padding(horizontal = 32.dp, vertical = 56.dp), Arrangement.spacedBy(10.dp), Alignment.CenterHorizontally,
) {
    Icon(icon, null, Modifier.size(40.dp), colors.quiet)
    Text(title, color = colors.text, style = Type.heading, textAlign = TextAlign.Center)
    Text(text, color = colors.quiet, style = Type.body, textAlign = TextAlign.Center)
    if (button != null) MainButton(button, Modifier.padding(top = 8.dp), onClick = onClick)
}

/** A row with a name and a size. `leading` is a box to tick or an icon. */
@Composable
fun ItemRow(
    name: String, detail: String?, bytes: Long, modifier: Modifier = Modifier, onClick: (() -> Unit)? = null, leading: @Composable () -> Unit, badge: @Composable () -> Unit = {},
    notes: @Composable () -> Unit = {}, trailing: @Composable () -> Unit = {},
    /** `detail` is to be read to its end, not a path. */ isSentence: Boolean = false,
) = Row(
    modifier.fillMaxWidth().then(if (onClick != null) Modifier.clickable(onClick = onClick) else Modifier).heightIn(min = 60.dp).padding(start = EDGE, end = EDGE, top = 9.dp, bottom = 9.dp),
    Arrangement.spacedBy(14.dp), Alignment.CenterVertically,
) {
    leading()
    Column(Modifier.weight(1f), Arrangement.spacedBy(1.dp)) {
        Text(name, color = colors.text, style = Type.body, maxLines = 1, overflow = TextOverflow.MiddleEllipsis)
        if (detail != null) Quiet(detail, isOneLine = !isSentence)
        notes()
    }
    Column(horizontalAlignment = Alignment.End, verticalArrangement = Arrangement.spacedBy(3.dp)) {
        if (bytes >= 0) Text(sizeText(bytes), color = colors.text, style = Type.number)
        badge()
    }
    trailing()
}
