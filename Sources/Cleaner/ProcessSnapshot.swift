import Foundation

/// A process running for this user, named the ways a cache folder might be named after it.
public struct RunningApp: Sendable, Hashable {
    public var bundleIdentifier: String?
    public var bundleName: String?
    public var executableName: String

    public init(bundleIdentifier: String?, bundleName: String?, executableName: String) {
        self.bundleIdentifier = bundleIdentifier
        self.bundleName = bundleName
        self.executableName = executableName
    }

    var displayName: String { bundleName ?? executableName }
}

/// A file some running process holds open.
public struct OpenFile: Sendable, Hashable {
    public var path: String
    public var processName: String

    public init(path: String, processName: String) {
        self.path = path
        self.processName = processName
    }
}

/// What runs right now, taken at scan time and again right before the trash (F-0015).
public struct ProcessSnapshot: Sendable {
    public var apps: [RunningApp]
    public var openFiles: [OpenFile]
    /// Processes whose open files could not be listed. The guard then fails closed: it cannot rule out that they use an item.
    public var uninspected: [String]

    public init(apps: [RunningApp], openFiles: [OpenFile], uninspected: [String] = []) {
        self.apps = apps
        self.openFiles = openFiles
        self.uninspected = uninspected
    }
}
