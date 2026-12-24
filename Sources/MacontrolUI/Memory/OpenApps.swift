import AppKit
import Cleaner
import Darwin

extension MemorySource {
    static let system = MemorySource(
        reading: { MemoryReading.current() }, programs: { ProgramMemory.current() },
        closable: {
            let own = ancestors(of: getpid()), apps = NSWorkspace.shared.runningApplications
            let bundles = Set(apps.compactMap { $0.bundleURL?.path })
            return Set(apps.filter { app in
                // A helper inside another app's bundle quits with that app.
                if let path = app.bundleURL?.path, let outer = path.range(of: ".app/"), bundles.contains(String(path[..<outer.lowerBound]) + ".app") { return false }
                let isApple = app.bundleIdentifier?.hasPrefix("com.apple.") ?? false
                // Apple's menu bar and Dock agents come back at once, and so does the Finder.
                return !own.contains(app.processIdentifier) && app.bundleIdentifier != "com.apple.finder"
                    && (app.activationPolicy == .regular || (app.activationPolicy == .accessory && !isApple && app.bundleIdentifier != nil))
            }.map(\.processIdentifier))
        },
        quit: { NSRunningApplication(processIdentifier: $0)?.terminate() },
        isRunning: { NSRunningApplication(processIdentifier: $0).map { !$0.isTerminated } ?? false }
    )

    /// This process and the ones that started it: quitting the terminal that `mctl tui` runs in would end macontrol too.
    private static func ancestors(of process: pid_t) -> Set<pid_t> {
        var found: Set<pid_t> = [], next = process
        while next > 1, found.insert(next).inserted {
            var info = proc_bsdinfo()
            let size = Int32(MemoryLayout<proc_bsdinfo>.size)
            guard proc_pidinfo(next, PROC_PIDTBSDINFO, 0, &info, size) == size else { break }
            next = pid_t(info.pbi_ppid)
        }
        return found
    }
}
