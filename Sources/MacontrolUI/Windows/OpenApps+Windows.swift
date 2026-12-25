import Cleaner

extension MemorySource {
    static let system = MemorySource(
        reading: { MemoryReading.current() }, programs: { ProgramMemory.current() },
        closable: { OpenWindows.closable() }, quit: { OpenWindows.close($0) }, isRunning: { OpenWindows.isRunning($0) }
    )
}
