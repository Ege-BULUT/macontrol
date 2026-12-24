import Foundation
import MacontrolCore

/// What the Disk Map scans, picked in the toolbar.
public enum ScanScope: Hashable, Sendable {
    case home
    case startupDisk
    case folder(URL)

    var url: URL {
        switch self {
        case .home: FileManager.default.homeDirectoryForCurrentUser
        case .startupDisk: Here.startupDisk
        case .folder(let url): url
        }
    }

    var title: String {
        switch self {
        case .home: "Home"
        #if os(Windows)
        case .startupDisk: String(Here.root.path.prefix(2))
        #else
        case .startupDisk: FileManager.default.displayName(atPath: Here.root.path)
        #endif
        case .folder(let url): FileManager.default.displayName(atPath: url.path)
        }
    }

    var systemImage: String {
        switch self {
        case .home: "house"
        case .startupDisk: "internaldrive"
        case .folder: "folder"
        }
    }
}
