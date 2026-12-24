import Cleaner
import Foundation
import MacontrolCore
import ScanEngine

/// Copies, startup items and memory. All three only look: the user switches and quits things in macontrol itself.
extension Commands {
    var computer: [Command] { [duplicates, startup, memory] }

    private var duplicates: Command {
        Command(name: "duplicates", summary: "Files that hold exactly the same bytes. Compares contents, so a big folder takes a while. \"extraBytes\" is an upper bound: copies can share their space on the disk. In a plan, leave out the one named in \"keep\" and give it as copyOf for each copy: both are compared again right before a copy moves.", parameters: [
            Command.Parameter(name: "folder", help: "Where to look (default: your home, without Library, hidden folders and folders with a Git repository)", isPositional: true),
            Command.Parameter(name: "limit", kind: .int, help: "How many groups to list (default 20)"),
        ]) { arguments in
            let found = try await service.engine.duplicates(in: arguments["folder"]?.string.map(expand) ?? FileManager.default.homeDirectoryForCurrentUser)
            let shown = found.groups.prefix(max(1, arguments["limit"]?.int ?? 20))
            let extra = found.groups.reduce(0) { $0 + $1.extra }
            return Command.Output(
                json: .object([
                    "groups": .array(shown.map { group in
                        .object(["bytes": .bytes(group.size), "keep": .string(group.files[0].url.path), "copies": .array(group.files.dropFirst().map { .string($0.url.path) })])
                    }),
                    "total": .int(found.groups.count), "extraBytes": .bytes(extra), "unread": .int(found.unread),
                ]),
                text: (found.groups.isEmpty ? "No copies of \(ScanEngine.smallestDuplicate.formattedBytes) or more." : shown.map { group in
                    table([(group.size, "keep  \(group.files[0].url.path)")] + group.files.dropFirst().map { (group.size, "copy  \($0.url.path)") })
                }.joined(separator: "\n\n")
                    + (found.groups.count > shown.count ? "\n\n… and \(found.groups.count - shown.count) more (--limit)" : "")
                    + "\n\nThe copies hold at most \(extra.formattedBytes). Copies that share their space on the disk, as the ones made in Finder do, free less.")
                    + (found.unread > 0 ? " \(found.unread == 1 ? "1 file" : "\(found.unread) files") could not be read." : "")
            )
        }
    }

    private var startup: Command {
        Command(name: "startup", summary: "What starts on its own on this computer, and whether it is on. Only the user switches it, in macontrol's Startup screen. Not listed: " + StartupItem.systemsOwn) { _ in
            let items = await startupItems()
            return Command.Output(
                json: .array(items.map { item in
                    .object([
                        "name": .string(item.name), "label": .string(item.label), "program": item.program.map(JSON.string) ?? .null, "when": .string(item.when),
                        "on": .bool(item.isOn), "programIsMissing": .bool(item.isMissing), "needsAdministrator": .bool(item.control == .administrator),
                    ])
                }),
                text: (items.isEmpty ? "Nothing here starts on its own." : items.map { item in
                    ("\(item.isOn ? "on " : "off")  \(item.name)  \(item.when)" + (item.program.map { "  \($0)" } ?? "") + (item.isMissing ? "  (its program is gone)" : "")).printable
                }.joined(separator: "\n")) + "\n\n" + StartupItem.systemsOwn
            )
        }
    }

    private var memory: Command {
        Command(name: "memory", summary: "How the memory is used, and the user's own programs that hold the most. A size includes compressed and swapped memory, so together they can be more than the computer has. Only the user quits them.", parameters: [
            Command.Parameter(name: "limit", kind: .int, help: "How many programs to list (default 15)"),
        ]) { arguments in
            guard let reading = MemoryReading.current() else { throw CocoaError(.featureUnsupported) }
            let programs = ProgramMemory.current().prefix(max(1, arguments["limit"]?.int ?? 15))
            let pressure = switch reading.pressure {
            case .normal: "normal"
            case .tight: "tight"
            case .critical: "critical"
            }
            return Command.Output(
                json: .object([
                    "total": .bytes(reading.total), "available": .bytes(reading.available), "compressed": .bytes(reading.compressed), "swap": .bytes(reading.swap), "pressure": .string(pressure),
                    "programs": .array(programs.map { .object(["name": .string($0.name), "path": .string($0.id), "bytes": .bytes($0.bytes), "processes": .int($0.processes.count)]) }),
                ]),
                text: "\(reading.available.formattedBytes) available of \(reading.total.formattedBytes), pressure \(pressure), \(reading.swap.formattedBytes) moved out to the disk\n"
                    + table(programs.map { ($0.bytes, $0.name + ($0.processes.count > 1 ? "  (\($0.processes.count) processes)" : "")) })
            )
        }
    }
}
