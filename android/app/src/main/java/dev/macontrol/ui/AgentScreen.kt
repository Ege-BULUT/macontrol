package dev.macontrol.ui

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import dev.macontrol.Model
import dev.macontrol.agent.Plan
import dev.macontrol.core.countText
import dev.macontrol.core.sizeText

/** A plan an agent on the computer prepared. Only the buttons here carry it out. */
@Composable
fun AgentScreen(model: Model) {
    val plan = model.plan ?: return Guide()
    val isWaiting = plan.state == Plan.State.WAITING
    val bytes = plan.chosen.sumOf { it.bytes }
    Column(Modifier.fillMaxSize()) {
        LazyColumn(Modifier.weight(1f), contentPadding = PaddingValues(start = 14.dp, end = 14.dp, bottom = 14.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
            item("head") {
                Column(Modifier.padding(horizontal = 4.dp)) {
                    Text(plan.title, color = colors.text, style = Type.heading)
                    Quiet("Prepared by ${plan.agent}. " + when (plan.state) { Plan.State.WAITING -> "Waiting for you"; Plan.State.DONE -> "Done"; Plan.State.DECLINED -> "You declined it" })
                }
            }
            if (isWaiting && model.total > 0) item("space") { Space(model, bytes) }
            if (plan.problems.isNotEmpty()) item("problems") { Card { for (problem in plan.problems) Note(problem, Icons.warning, colors.review) } }
            items(plan.items, { it.path.toString() }) { PlanCard(it, isWaiting) { model.save(plan.toggled(it.path)) } }
        }
        if (isWaiting) Column {
            Line()
            Column(Modifier.padding(horizontal = EDGE, vertical = 10.dp), Arrangement.spacedBy(10.dp)) {
                Column {
                    Text("${countText(plan.chosen.size)} ticked, ${sizeText(bytes)}", color = colors.text, style = Type.strong)
                    Quiet("${plan.agent} sees your ticks and your answer.")
                }
                Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    SideButton("Decline", Modifier.weight(1f)) { model.save(plan.declined()) }
                    MainButton("Review…", Modifier.weight(1.4f), isEnabled = plan.chosen.isNotEmpty()) { model.review(plan) }
                }
            }
        }
    }
}

@Composable
private fun Space(model: Model, bytes: Long) = Card {
    val used = maxOf(0, model.total - model.free)
    for ((title, amount, detail) in listOf(Triple("Now", used, "${sizeText(model.free)} free"), Triple("After", maxOf(0, used - bytes), "${sizeText(model.free + bytes)} free, once the Trash is emptied"))) Column(
        Modifier.padding(vertical = 5.dp), Arrangement.spacedBy(5.dp),
    ) {
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) { Text(title, Modifier.alignByBaseline(), colors.text, style = Type.strong); Quiet(detail, Modifier.alignByBaseline()) }
        ShareBar(amount.toDouble() / model.total, height = 10, color = if (title == "Now") colors.quiet else colors.accent)
    }
}

@Composable
private fun PlanCard(item: Plan.Item, isWaiting: Boolean, toggle: () -> Unit) = Card(
    if (isWaiting && item.hold == null) Modifier.toggleable(item.isTicked, role = Role.Checkbox) { toggle() } else Modifier, PaddingValues(16.dp),
) {
    Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
        if (item.hold != null) Icon(Icons.lock, null, Modifier.size(22.dp), colors.quiet) else CheckMark(item.isTicked, isWaiting)
        Column(Modifier.weight(1f), Arrangement.spacedBy(3.dp)) {
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp), verticalAlignment = Alignment.CenterVertically) {
                Text(item.path.fileName.toString(), Modifier.weight(1f), colors.text, style = Type.strong, maxLines = 2, overflow = TextOverflow.MiddleEllipsis)
                Text(sizeText(item.bytes), color = colors.text, style = Type.number)
            }
            if (item.hold == null) Row(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.CenterVertically) { SafetyBadge(item.safety); Quiet(item.rule?.title ?: "Not in macontrol's catalog") }
            Quiet(item.path.parent.toString())
            if (item.hold != null) Note(item.hold, Icons.lock, colors.review)
            else if (item.result != null) {
                val isGone = item.result.startsWith("moved")
                Note(item.result.replaceFirstChar { it.uppercase() }, if (isGone) Icons.check else if (item.isTicked) Icons.warning else Icons.info, if (isGone) colors.safe else if (item.isTicked) colors.review else colors.quiet)
            }
            for ((title, text) in listOf(
                // The agent's own words are marked as such: the rest is macontrol's.
                "The agent says" to item.why,
                "Without it" to (item.rule?.note ?: "macontrol does not know what this is, so it can't say what removing it changes.").takeIf { isWaiting && item.hold == null },
            )) if (text != null) Column(Modifier.padding(top = 5.dp)) {
                Quiet(title)
                Text(text, color = colors.text, style = Type.body)
            }
        }
    }
}

@Composable
private fun Guide() = Column(Modifier.fillMaxWidth().verticalScroll(rememberScrollState()).padding(horizontal = 14.dp).padding(bottom = 18.dp), Arrangement.spacedBy(14.dp)) {
    Text(
        "An agent on your computer, such as Claude Code or Codex, can look at this phone's storage and prepare a plan. You see it here, with the reason for every item, and decide.",
        Modifier.padding(horizontal = 4.dp), colors.text, style = Type.body,
    )
    Card {
        Text("How to start", color = colors.text, style = Type.heading)
        for ((number, step) in listOf(
            "Turn on USB debugging in Android's developer options.", "Connect the phone to the computer with a cable and allow it.", "Tell your agent to run this:",
        ).withIndex()) Text("${number + 1}. $step", Modifier.padding(top = 8.dp), colors.text, style = Type.body)
        Column(Modifier.padding(top = 8.dp)) { Command("adb shell content read --uri content://dev.macontrol.agent/help") }
    }
    Note("The agent can only propose. Nothing on the computer can approve a plan, and what you approve goes to the Trash.", Icons.lock, modifier = Modifier.padding(horizontal = 4.dp))
}
