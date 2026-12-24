@testable import Cleaner
import Foundation
import Testing

@Suite struct MemoryTests {
    @Test func everythingInsideAnAppIsThatApp() {
        let programs = ProgramMemory.grouped([
            (3, "/Applications/Web.app/Contents/MacOS/Web", 100),
            (9, "/Applications/Web.app/Contents/Frameworks/Helper.app/Contents/MacOS/Helper", 300),
            (5, "/opt/node/bin/node", 250), (6, "/opt/node/bin/node", 1),
        ])
        #expect(programs == [
            ProgramMemory(id: "/Applications/Web.app", bytes: 400, processes: [3, 9]), ProgramMemory(id: "/opt/node/bin/node", bytes: 251, processes: [5, 6]),
        ])
        #expect(programs.map(\.name) == ["Web", "node"])
        #expect(ProgramMemory(id: #"C:\Program Files\Web\web.exe"#, bytes: 0, processes: []).name == "web")
    }

    /// The figures of this Mac: they must add up, and this very process must be on the list.
    @Test func readsThisMac() throws {
        let reading = try #require(MemoryReading.current())
        #expect(reading.total == ProcessInfo.processInfo.physicalMemory)
        #expect(reading.programs > 0 && reading.system > 0 && reading.used + reading.available == reading.total)
        let own = try #require(ProgramMemory.current().first { $0.processes.contains(ProcessInfo.processInfo.processIdentifier) })
        #expect(own.bytes > 1_000_000)
    }
}
