import Cleaner
import Foundation
import MacontrolCore
import ScanEngine

extension DuplicatesModel {
    /// Fictional files; nothing is read or moved.
    public static func demo() -> DuplicatesModel {
        var inode: UInt64 = 0
        func group(_ size: UInt64, _ paths: String...) -> DuplicateGroup {
            DuplicateGroup(files: paths.enumerated().map { index, path in
                inode += 1
                return DuplicateFile(
                    url: URL(fileURLWithPath: "/Users/demo/" + path), identity: FileIdentity(device: 1, inode: inode), allocated: size,
                    created: Date(timeIntervalSince1970: 1_772_000_000 + Double(index) * 5_900_000)
                )
            }, size: size)
        }
        let model = DuplicatesModel(engine: nil, trash: nil, groups: [
            group(3_420_000_000, "Movies/Kapadokya 2025.mov", "Downloads/Kapadokya 2025.mov", "Desktop/for Deniz/Kapadokya 2025 copy.mov"),
            group(1_860_000_000, "Documents/Installers/Xcode tools.dmg", "Downloads/Xcode tools (1).dmg"),
            group(212_000_000, "Pictures/Scans/house-plans.tiff", "Documents/House/house-plans.tiff"),
            group(18_400_000, "Documents/Thesis/thesis-final.pdf", "Downloads/thesis-final.pdf", "Documents/Thesis/old/thesis-final 2.pdf"),
        ])
        model.support = .demo
        model.keepOnly(model.groups[0].files[0], in: model.groups[0])
        model.keepOnly(model.groups[1].files[0], in: model.groups[1])
        return model
    }
}

extension MemoryModel {
    public static func demo() -> MemoryModel {
        let programs = [
            ProgramMemory(id: "/Applications/Browser.app", bytes: 4_910_000_000, processes: Array(100..<131)),
            ProgramMemory(id: "/Applications/Xcode.app", bytes: 3_270_000_000, processes: [200, 201, 202]),
            ProgramMemory(id: "/opt/tools/node", bytes: 1_120_000_000, processes: [300, 301]),
            ProgramMemory(id: "/Applications/Music.app", bytes: 412_000_000, processes: [400]),
            ProgramMemory(id: "/Applications/Notes.app", bytes: 168_000_000, processes: [500]),
            ProgramMemory(id: "/System/Library/CoreServices/Dock.app", bytes: 96_000_000, processes: [600]),
        ]
        return MemoryModel(source: MemorySource(
            reading: { MemoryReading(total: 17_179_869_184, programs: 7_600_000_000, system: 2_700_000_000, compressed: 3_100_000_000, swap: 2_300_000_000, pressure: .tight) },
            programs: { programs }, closable: { [100, 200, 400, 500] }, quit: { _ in }, isRunning: { _ in false }
        ))
    }
}

extension StartupModel {
    public static func demo() -> StartupModel {
        func item(_ name: String, _ program: String, _ when: String, isOn: Bool = true, isMissing: Bool = false, _ control: StartupItem.Control = .user) -> StartupItem {
            StartupItem(id: "/Users/demo/Library/LaunchAgents/\(name).plist", name: name, label: name, program: program, when: when, isOn: isOn, isMissing: isMissing, control: control)
        }
        return StartupModel(system: nil, items: [
            item("Browser Updater", "/Applications/Browser.app/Contents/MacOS/Updater", "On a schedule, for you"),
            item("Music Helper", "/Applications/Music.app/Contents/MacOS/Helper", "At startup, for you", isOn: false),
            item("com.example.oldsync", "/Users/demo/Downloads/oldsync", "At startup, for you", isMissing: true),
            item("Remote Desktop", "/Applications/Remote Desktop.app/Contents/MacOS/Agent", "At startup, for everyone"),
            item("Remote Desktop Service", "/Applications/Remote Desktop.app/Contents/MacOS/service", "At startup, for the whole Mac", .administrator),
        ])
    }
}
