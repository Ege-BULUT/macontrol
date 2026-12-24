import Foundation
import MacontrolCore
#if canImport(os)
import os
#endif

/// How much trust a rule's matches get in the UI (F-0027).
public enum SafetyLevel: String, Codable, Sendable, CaseIterable {
    /// Regenerable data. Preselected.
    case safe
    /// Usually fine, but the user should look first. Shown unselected, with the rule's note.
    case review
    /// Listed with size and Reveal in Finder only; never part of a bulk clean (backups, archives).
    case manual
}

public enum CleanupCategory: String, Codable, Sendable, CaseIterable {
    case appCaches
    case logs
    case developer
    case browsers
    case system
}

public struct CleanupRule: Codable, Sendable, Identifiable, Hashable {
    public var id: String
    public var title: String
    public var category: CleanupCategory
    public var safety: SafetyLevel
    /// Patterns under `~/` or an allowed absolute root. `*` may appear in the last component only.
    public var paths: [String]
    /// Matches newer than this are skipped. `nil` uses the cleaner's in-use guard only.
    public var minimumAgeDays: Int?
    /// Why this is safe (or not), shown to the user.
    public var note: String
    /// Apps and tools that use the matches (bundle ids, app or executable names); a match is skipped
    /// while any of them runs. `[]` declares the matches ownerless. `nil`, for catch-all cache rules
    /// only, takes the owner from a reverse-DNS folder name, and a match without one is never
    /// preselected (F-0015).
    public var owners: [String]?
    /// For folders that hold one entry per version: this many of the highest version numbers are always skipped.
    public var keepNewest: Int?

    public init(
        id: String, title: String, category: CleanupCategory, safety: SafetyLevel, paths: [String],
        minimumAgeDays: Int?, note: String, owners: [String]? = nil, keepNewest: Int? = nil
    ) {
        self.id = id
        self.title = title
        self.category = category
        self.safety = safety
        self.paths = paths
        self.minimumAgeDays = minimumAgeDays
        self.note = note
        self.owners = owners
        self.keepNewest = keepNewest
    }
}

/// The rule set. Loaded only from the signed app bundle, never from a user-writable file (F-0021).
public struct CleanupCatalog: Codable, Sendable {
    public var version: Int
    public var rules: [CleanupRule]

    public init(version: Int, rules: [CleanupRule]) {
        self.version = version
        self.rules = rules
    }

    /// The catalog shipped inside the signed app, with invalid rules dropped and logged (F-0021, F-0032).
    public static func bundled() throws -> CleanupCatalog {
        let (catalog, rejections) = try unvalidatedBundled().validated()
        #if canImport(os)
        for rejection in rejections {
            Logger(subsystem: "Macontrol", category: "Cleaner")
                .error("dropped rule \(rejection.ruleID, privacy: .public): \(rejection.pattern, privacy: .public) is \(rejection.reason, privacy: .public)")
        }
        #endif
        return catalog
    }

    static func unvalidatedBundled() throws -> CleanupCatalog {
        let resources = Bundle.inApp("macontrol_Cleaner") ?? Bundle.module
        #if os(Windows)
        let name = "catalog-windows"
        #else
        let name = "catalog"
        #endif
        guard let url = resources.url(forResource: name, withExtension: "json") else {
            throw CocoaError(.fileNoSuchFile)
        }
        return try JSONDecoder().decode(CleanupCatalog.self, from: Data(contentsOf: url))
    }
}
