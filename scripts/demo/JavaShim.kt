// The few things of java.lang that the galaxy code uses.
package dev.macontrol.cosmos

import kotlin.math.floor

internal object Math {
    fun round(value: Double) = floor(value + 0.5).toInt()
}

internal object Character {
    fun charCount(point: Int) = if (point >= 0x10000) 2 else 1
}

internal fun String.codePointAt(index: Int): Int {
    val high = this[index]
    if (!high.isHighSurrogate() || index + 1 >= length || !this[index + 1].isLowSurrogate()) return high.code
    return 0x10000 + ((high.code - 0xD800) shl 10) + (this[index + 1].code - 0xDC00)
}

internal fun String.codePointCount(start: Int, end: Int) = (start until end).count { !this[it].isLowSurrogate() }
