#if os(macOS)
import Darwin
#endif
import Foundation
import MacontrolCore

struct CatalogMatch: Sendable, Hashable {
    var rule: CleanupRule
    var url: URL
    /// One of the rule's `keepNewest` versions: listed, never cleaned.
    var isKept = false
}

/// Turns validated patterns into concrete items, in-process (F-0025: a glob handed to a shell as a
/// quoted string matched nothing while the preview counted it). Blocking: call it off the cooperative pool.
struct CatalogMatcher: Sendable {
    /// Real path of home, so a symlinked home still works and results name the real objects.
    let home: URL

    init(home: URL) {
        self.home = Self.realPath(home.path).map(URL.init(fileURLWithPath:)) ?? home
    }

    /// Every match of every rule. Where matches overlap, the more specific one wins: `Caches/Google`
    /// from the generic cache rule gives way to `Caches/Google/Chrome` from the browser rule, and of
    /// two equal paths the rule listed first keeps it. So no byte is offered twice.
    func matches(for rules: [CleanupRule]) -> [CatalogMatch] {
        var seen = Set<String>()
        let unique = rules
            .flatMap { rule in matches(of: rule).map { (match: $0, folder: $0.url.path + "/") } }
            .filter { seen.insert($0.folder).inserted }
        // Sorted bytewise, everything inside `folder/` directly follows it, so neighbours tell containment.
        let folders = unique.map(\.folder).sorted { $0.utf8.lexicographicallyPrecedes($1.utf8) }
        let containers = Set(zip(folders, folders.dropFirst()).filter { $1.utf8.starts(with: $0.utf8) }.map(\.0))
        return unique.filter { !containers.contains($0.folder) }.map(\.match)
    }

    private func matches(of rule: CleanupRule) -> [CatalogMatch] {
        rule.paths.flatMap { pattern in
            let urls = expand(pattern)
            // Numeric compare, so 2.1.100 is newer than 2.1.99.
            let newest = urls.sorted { $0.lastPathComponent.compare($1.lastPathComponent, options: .numeric) == .orderedDescending }
                .prefix(rule.keepNewest ?? 0)
            return urls.map { CatalogMatch(rule: rule, url: $0, isKept: newest.contains($0)) }
        }
    }

    /// Matches carry the on-disk spelling, so a rule and the catch-all name the same folder the same way
    /// on a case-insensitive volume.
    func expand(_ pattern: String) -> [URL] {
        let url = pattern.hasPrefix("~/") ? home.appendingPathComponent(String(pattern.dropFirst(2))) : URL(fileURLWithPath: pattern)
        let parent = url.deletingLastPathComponent().path
        // A symlink anywhere above the match could point the rule at user files: refuse the whole pattern.
        // Only the letter case may differ from the rule's spelling.
        guard let real = Self.realPath(parent), real.compare(parent, options: .caseInsensitive) == .orderedSame else { return [] }
        let names = (try? FileManager.default.contentsOfDirectory(atPath: real)) ?? []
        let leaf = url.lastPathComponent
        return names.sorted().filter { Self.matches(leaf, $0) }.map { URL(fileURLWithPath: real).appendingPathComponent($0) }
    }

    static func matches(_ pattern: String, _ name: String) -> Bool {
        #if os(Windows)
        // `*` alone: the catalog uses nothing else, and Windows has no fnmatch.
        let parts = pattern.lowercased().split(separator: "*", omittingEmptySubsequences: false)
        var rest = name.lowercased()[...]
        guard parts.count > 1 else { return rest == parts[0] }
        guard rest.hasPrefix(parts[0]) else { return false }
        rest = rest.dropFirst(parts[0].count)
        for part in parts.dropFirst().dropLast() where !part.isEmpty {
            guard let found = rest.range(of: part) else { return false }
            rest = rest[found.upperBound...]
        }
        return rest.hasSuffix(parts[parts.count - 1])
        #else
        return fnmatch(pattern, name, FNM_CASEFOLD) == 0
        #endif
    }

    static func realPath(_ path: String) -> String? {
        #if os(Windows)
        return try? WindowsFile(path, followingLinks: true).path()
        #else
        guard let resolved = realpath(path, nil) else { return nil }
        defer { free(resolved) }
        return String(cString: resolved)
        #endif
    }
}
