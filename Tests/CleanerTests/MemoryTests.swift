@testable import Cleaner
import Foundation
import Testing

@Suite struct MemoryTests {
    @Test func everythingInsideAnAppIsThatApp() {
        let programs = ProgramMemory.grouped([
            (3, "/Applications/Web.app/Contents/MacOS/Web", 100),
            (9, "/Applications/Web.app/Contents/Frameworks/Helper.app/Contents/MacOS/Helper", 300),
            (5, "/opt/node/bin/node", 250), (6, "/opt/node/bin/node", 1),
            (7, "/Applications/Tools.app/Contents/Developer/Applications/Phone.app/Contents/MacOS/Phone", 20), (8, "/Applications/Tools.app/Contents/lib/server", 10),
        ])
        #expect(programs == [
            ProgramMemory(id: "/Applications/Web.app", bytes: 400, processes: [3, 9]), ProgramMemory(id: "/opt/node/bin/node", bytes: 251, processes: [5, 6]),
            ProgramMemory(id: "/Applications/Tools.app/Contents/Developer/Applications/Phone.app", bytes: 20, processes: [7]), ProgramMemory(id: "/Applications/Tools.app", bytes: 10, processes: [8]),
        ])
        #expect(programs.map(\.name) == ["Web", "node", "Phone", "Tools"])
        // The holder is closed, and the app in it runs on.
        #expect(ProgramMemory.grouped([(1, "/A/Tool.app/Contents/emulator/Phone.app/Contents/MacOS/Phone", 5)], apart: ["/A/Tool.app/Contents/emulator/Phone.app"]).map(\.name) == ["Phone"])
        #expect(ProgramMemory(id: "/opt/app", bytes: 0, processes: []).name == "app")
        #expect(ProgramMemory(id: #"C:\Program Files\Web\web.exe"#, bytes: 0, processes: []).name == "web")
    }

    @Test func availableIsWhatNobodyHolds() {
        func reading(_ programs: UInt64) -> MemoryReading { MemoryReading(total: 100, programs: programs, system: 20, compressed: 5, swap: 50, pressure: .normal) }
        #expect(reading(30).used == 55 && reading(30).available == 45)
        // The figures are not read in one moment, so they can be more than there is.
        #expect(reading(90).used == 100 && reading(90).available == 0)
    }

    /// The figures of this Mac, and this very process must be on the list.
    @Test func readsThisMac() throws {
        let reading = try #require(MemoryReading.current())
        #expect(reading.total == ProcessInfo.processInfo.physicalMemory)
        #expect(reading.programs > 0 && reading.system > 0 && reading.available > 0)
        let own = try #require(ProgramMemory.current().first { $0.processes.contains(ProcessInfo.processInfo.processIdentifier) })
        #expect(own.bytes > 1_000_000)
    }
}
