package dev.macontrol

import org.junit.Assert.assertEquals
import org.junit.Test
import java.io.File

/** Only `safety/Trash.kt` moves or deletes a file. The Android half of `SinkAuditTests.swift`; do not widen it to make a change pass. */
class SinkTest {
    private val sinks = Regex(
        """Files\.(move|delete|deleteIfExists|copy|write|writeString|newOutputStream|newBufferedWriter|setAttribute|createSymbolicLink)\b|""" +
            """\.(delete|deleteRecursively|deleteOnExit|renameTo|moveTo|copyRecursively|copyTo|deleteIfExists|deleteExisting)\(|""" +
            """Os\.(rename|remove|unlink|chmod|chown)|ContentResolver\.delete|deleteDocument|createDeleteRequest|createTrashRequest|""" +
            """Runtime\.getRuntime|ProcessBuilder|deletePackage|clearApplicationUserData|killBackgroundProcesses|forceStopPackage""",
    )

    @Test fun onlyTheTrashTouchesFiles() {
        val sources = File("src/main/java/dev/macontrol")
        val offenders = sources.walk().filter { it.extension == "kt" && it.relativeTo(sources).path != "safety/Trash.kt" }.flatMap { file ->
            file.readLines().filter { !it.trim().startsWith("//") && !it.trim().startsWith("*") }.mapNotNull { line -> sinks.find(line)?.let { "${file.name}: ${it.value}" } }
        }.toList()
        assertEquals(emptyList<String>(), offenders)
        assertEquals("The pattern still finds the ones that are allowed", true, sinks.containsMatchIn(File(sources, "safety/Trash.kt").readText()))
    }
}
