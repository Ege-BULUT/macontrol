import AppKit
import Cleaner
import Darwin

extension MemorySource {
    static let system = MemorySource(
        reading: { MemoryReading.current() }, programs: { ProgramMemory.current(apart: openInside()) },
        closable: {
            let own = ancestors(of: getpid()), apart = openInside()
            return Set(NSWorkspace.shared.runningApplications.filter { app in
                // A part of another app is listed under that app's name, so asking it would quit something the question
                // does not name.
                if let path = (app.bundleURL ?? app.executableURL)?.path, let holder = ProgramMemory.app(holding: path + "/"), holder != path, !apart.contains(path) { return false }
                let isApple = app.bundleIdentifier?.hasPrefix("com.apple.") ?? false
                // Apple's menu bar and Dock agents come back at once, and so does the Finder.
                return !own.contains(app.processIdentifier) && parent(of: app.processIdentifier) != nil && app.bundleIdentifier != "com.apple.finder"
                    && (app.activationPolicy == .regular || (app.activationPolicy == .accessory && !isApple && app.bundleIdentifier != nil))
            }.map(\.processIdentifier))
        },
        quit: { NSRunningApplication(processIdentifier: $0)?.terminate() },
        // macOS may keep an app on its list whose process is long gone.
        isRunning: { parent(of: $0) != nil && NSRunningApplication(processIdentifier: $0).map { !$0.isTerminated } ?? false }
    )

    /// Open apps inside another app that is closed, such as the emulator that a development tool started and left behind:
    /// they are apps of their own.
    nonisolated private static func openInside() -> Set<String> {
        let open = NSWorkspace.shared.runningApplications.compactMap { app in app.bundleURL.map { (path: $0.path, isApp: app.activationPolicy == .regular) } }
        let paths = Set(open.map(\.path))
        return Set(open.filter { app in app.isApp && ProgramMemory.app(holding: app.path + "/").map { $0 != app.path && !paths.contains($0) } ?? false }.map(\.path))
    }

    /// This process and the ones that started it: quitting the terminal that `mctl tui` runs in would end macontrol too.
    nonisolated static func ancestors(of process: pid_t) -> Set<pid_t> {
        var found: Set<pid_t> = [], next = process
        while next > 1, found.insert(next).inserted, let parent = parent(of: next) { next = parent }
        return found
    }

    /// Nil when there is no such process. The short form, because the kernel gives the long one only for the user's own
    /// processes, and Terminal starts a shell through `login`, which belongs to root.
    nonisolated static func parent(of process: pid_t) -> pid_t? {
        var info = proc_bsdshortinfo()
        let size = Int32(MemoryLayout<proc_bsdshortinfo>.size)
        return proc_pidinfo(process, PROC_PIDT_SHORTBSDINFO, 0, &info, size) == size ? pid_t(info.pbsi_ppid) : nil
    }
}
