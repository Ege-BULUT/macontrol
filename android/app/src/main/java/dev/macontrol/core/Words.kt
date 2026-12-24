package dev.macontrol.core

import java.util.Locale

/** Sizes in decimal units, as Android's Settings and the Mac app show them: "213.81 GB". */
fun sizeText(bytes: Long): String {
    if (bytes < 1000) return "$bytes B"
    var value = bytes / 1000.0
    var unit = 0
    while (value >= 999.95 && unit < UNITS.lastIndex) { value /= 1000; unit++ }
    val digits = when (unit) { 0 -> 0; 1 -> 1; else -> 2 }
    // Locale.ROOT: the app's words are English everywhere, so its numbers are too.
    val number = String.format(Locale.ROOT, "%.${digits}f", value)
    return (if ('.' in number) number.trimEnd('0').trimEnd('.') else number) + " " + UNITS[unit]
}
private val UNITS = listOf("KB", "MB", "GB", "TB")

fun countText(count: Int, one: String = "item", many: String = one + "s") = String.format(Locale.ROOT, "%,d ", count) + if (count == 1) one else many
