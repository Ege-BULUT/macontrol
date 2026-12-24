import Foundation

/// How this computer's memory is used right now.
public struct MemoryReading: Sendable, Equatable {
    /// The system's own judgement of how short it is.
    public enum Pressure: Sendable { case normal, tight, critical }

    public var total: UInt64
    /// What programs hold, without what they said may be thrown away.
    public var programs: UInt64
    /// The system's own, which can't be moved out.
    public var system: UInt64
    /// Memory of programs that wait, squeezed together to make room.
    public var compressed: UInt64
    /// Moved out to the disk.
    public var swap: UInt64
    public var pressure: Pressure

    public init(total: UInt64, programs: UInt64, system: UInt64, compressed: UInt64, swap: UInt64, pressure: Pressure) {
        self.total = total
        self.programs = programs
        self.system = system
        self.compressed = compressed
        self.swap = swap
        self.pressure = pressure
    }

    public var used: UInt64 { min(programs + system + compressed, total) }
    /// Free, or keeping copies of files that the system drops the moment a program needs the room.
    public var available: UInt64 { total - used }
}

/// One program and its helpers.
public struct ProgramMemory: Sendable, Hashable, Identifiable {
    /// The app's bundle, else the program's file.
    public var id: String
    public var bytes: UInt64
    public var processes: [Int32]

    public init(id: String, bytes: UInt64, processes: [Int32]) {
        self.id = id
        self.bytes = bytes
        self.processes = processes
    }

    public var name: String {
        // The pages of Safari and of every app that shows web pages.
        if id.hasSuffix("com.apple.WebKit.WebContent") { return "Web pages of Safari and other apps" }
        let name = id.lastPathComponentName
        return ["app", "exe"].contains(name.pathExtensionName.lowercased()) ? String(name.dropLast(4)) : name
    }

    /// Adds up what each process holds by program, largest first. Everything inside an app's bundle is that app.
    static func grouped(_ processes: [(id: Int32, path: String, bytes: UInt64)]) -> [ProgramMemory] {
        let programs = Dictionary(grouping: processes) { process in
            process.path.range(of: ".app/").map { String(process.path[..<$0.lowerBound]) + ".app" } ?? process.path
        }
        return programs.map { ProgramMemory(id: $0, bytes: $1.reduce(0) { $0 + $1.bytes }, processes: $1.map(\.id).sorted()) }
            .sorted { ($0.bytes, $1.id) > ($1.bytes, $0.id) }
    }
}

private extension String {
    var lastPathComponentName: String { split(whereSeparator: { $0 == "/" || $0 == "\\" }).last.map(String.init) ?? self }
    var pathExtensionName: String { split(separator: ".").last.map(String.init) ?? "" }
}
