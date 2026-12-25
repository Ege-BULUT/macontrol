// What the browser build needs in place of the files that only exist on Android.
package dev.macontrol.core

data class Stamp(val isFolder: Boolean, val inode: Long, val changed: Long, val size: Long)
data class Contents(val files: Int, val bytes: Long, val newest: Long)
