#if os(macOS)
import AppKit
#endif
import Cleaner
import Foundation
import MacontrolCore

extension CleanupItem {
    var name: String { url.lastPathComponent }
}

extension CleanupCategory {
    var title: String {
        switch self {
        case .appCaches: "App caches"
        case .logs: "Logs"
        case .developer: "Developer"
        case .browsers: "Browsers"
        case .system: "System"
        }
    }

    var systemImage: String {
        switch self {
        case .appCaches: "square.stack.3d.up.fill"
        case .logs: "doc.text.fill"
        case .developer: "hammer.fill"
        case .browsers: "globe"
        case .system: "gearshape.fill"
        }
    }
}

extension SafetyLevel {
    var title: String {
        switch self {
        case .safe: "Safe"
        case .review: "Review"
        case .manual: "Manual"
        }
    }

    /// What the level means, under the rule's own note in the badge popover.
    var explanation: String {
        switch self {
        case .safe: "Rebuilt automatically when needed. Selected for you."
        case .review: "Usually fine to remove, but look first. Not selected for you."
        case .manual: "Never part of a bulk clean. Open it in \(Here.fileManager) and decide yourself."
        }
    }
}

extension URL {
    /// The path with the home folder shown as `~`.
    var displayPath: String {
        #if os(Windows)
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        return path == home ? "~" : path.hasPrefix(home + "/") ? "~" + path.dropFirst(home.count) : path
        #else
        return (path as NSString).abbreviatingWithTildeInPath
        #endif
    }

    #if os(macOS)
    /// Shows the item selected in a Finder window. Never opens or runs it.
    func revealInFinder() {
        NSWorkspace.shared.activateFileViewerSelecting([self])
    }
    #endif
}
