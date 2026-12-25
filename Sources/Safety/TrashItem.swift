import Foundation
import MacontrolCore

/// One thing the user asked to move to the Trash.
public struct TrashItem: Sendable, Hashable {
    public var url: URL
    /// Identity the scan saw. If the path names another object now, the item is refused.
    public var expectedIdentity: FileIdentity?
    /// Descendants the user unchecked. The item is then trashed piece by piece so these stay (F-0026).
    public var keep: [URL]
    /// The scan's on-disk size, recorded in the journal for History.
    public var allocated: UInt64
    /// Remove this item only if nothing exists at this path when its turn comes. An app's leftovers name the
    /// app's bundle here, so no leftover is touched while the app is installed (DESIGN-debloat section 2.1).
    public var requiresGone: URL?
    /// Remove this item only while this other file holds exactly the same bytes, compared when the item's turn comes.
    /// Every duplicate names the copy that stays, so no batch can take the last one.
    public var requiresCopy: URL?
    /// The app this item belongs to, if any: the administrator helper lets an Apple-named item in /Library go only
    /// when its name starts with this identifier (T-0075).
    public var bundleIdentifier: String?

    public init(
        url: URL, expectedIdentity: FileIdentity?, keep: [URL] = [], allocated: UInt64 = 0, requiresGone: URL? = nil,
        requiresCopy: URL? = nil, bundleIdentifier: String? = nil
    ) {
        self.url = url
        self.expectedIdentity = expectedIdentity
        self.keep = keep
        self.allocated = allocated
        self.requiresGone = requiresGone
        self.requiresCopy = requiresCopy
        self.bundleIdentifier = bundleIdentifier
    }
}

extension TrashItem {
    /// A file in a Trash keeps its bytes only until the next emptying, so it is never the copy that stays. `path` is the
    /// real one, with links resolved.
    public static func isInTrash(_ path: String) -> Bool {
        path.lowercased().split(separator: "/").contains { [".trash", ".trashes", "$recycle.bin"].contains($0) }
    }
}

extension TrashOutcome {
    /// Two macontrols that keep opposite files of one pair must take turns, and this one did not get its turn.
    static func noTurn(_ item: TrashItem) -> TrashOutcome {
        .failed(item.url, message: "Not moved, because another macontrol is moving copies. Try again in a moment.")
    }

    static func stopped(_ item: TrashItem) -> TrashOutcome { .failed(item.url, message: "Not moved, because you stopped it.") }

    /// `TrashItem.requiresCopy` did not hold when the item's turn came.
    static func noCopyLeft(_ item: TrashItem, _ copy: URL) -> TrashOutcome {
        #if os(Windows)
        // Neither can be compared then: the bytes could change meanwhile.
        .failed(item.url, message: "Not moved, because \(copy.path) is no longer an exact copy of it, or a program is writing to one of the two.")
        #else
        .failed(item.url, message: "Not moved, because \(copy.path) is no longer an exact copy of it.")
        #endif
    }
}

/// Who proposed a batch when it was not the person at the app, recorded on its journal lines for History.
public struct RemovalOrigin: Sendable, Hashable {
    public var agent: String
    /// Why each item goes, by the path given in its `TrashItem`.
    public var reasons: [URL: String]

    public init(agent: String, reasons: [URL: String] = [:]) {
        self.agent = agent
        self.reasons = reasons
    }
}

/// Where a batch's items end up: the Trash (v1, the default), or gone for good (hardcore mode).
public enum DeletionMode: String, Sendable, Hashable, Codable {
    case trash, permanent
}

public enum RefusalReason: Error, Sendable, Hashable {
    /// A location macontrol never deletes, or never deletes inside; the string names it for the user.
    case protectedLocation(String)
    /// SIP-restricted, sealed or read-only.
    case systemProtected
    /// The user set the Locked flag. It is never cleared for them (F-0024, F-0070).
    case locked
    /// A folder holding an item the user locked; the string is that item's path inside the folder. Moving the
    /// folder would carry the locked item into the Trash, one Empty Trash away from deletion.
    case holdsLocked(String)
    /// The path now names a different object than the scan saw.
    case identityChanged
    case missing
    /// Inside iCloud Drive or a cloud provider folder: deleting there deletes on every device.
    case needsCloudConfirmation
    /// Not writable by this user (root-owned, as a rule), or nested past PATH_MAX. v1 has no privileged
    /// helper; the UI offers Reveal in Finder.
    case needsAdministrator
    /// Used by callers that have no TrashService (previews, demo mode). TrashService never returns it.
    case notImplemented
}

public enum TrashOutcome: Sendable, Hashable {
    case trashed(original: URL, trashedTo: URL)
    /// Gone for good (permanent mode).
    case deleted(original: URL)
    case refused(URL, RefusalReason)
    case failed(URL, message: String)
}

public enum RestoreOutcome: Sendable, Hashable {
    case restored(URL)
    case failed(URL, message: String)
}

public struct TrashReport: Sendable {
    public var batch: UUID
    public var outcomes: [TrashOutcome]
    /// What the user should know about an item that went, shown with its outcome: a LaunchDaemon the administrator
    /// helper removed without stopping, "Its background service may keep running until the next restart."
    public var notes: [URL: String]

    public init(batch: UUID, outcomes: [TrashOutcome], notes: [URL: String] = [:]) {
        self.batch = batch
        self.outcomes = outcomes
        self.notes = notes
    }
}
