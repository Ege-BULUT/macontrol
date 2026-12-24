@testable import Cleaner
import Foundation
import Testing
import TestSupport

@Suite struct CatalogMatcherTests {
    /// Review probe5: the overlap check was O(n²), 2.36 s for 2000 matches. Sorted neighbours make it n log n.
    @Test func thousandsOfMatchesResolveQuickly() throws {
        let home = try TemporaryDirectory()
        for index in 0..<3000 { try home.directory("Library/Caches/app\(index)") }
        let rules = [CleanupRule(id: "caches", title: "", category: .appCaches, safety: .safe, paths: ["~/Library/Caches/*"], minimumAgeDays: nil, note: "")]

        let start = ContinuousClock.now
        let matches = CatalogMatcher(home: home.url).matches(for: rules)

        #expect(matches.count == 3000)
        #expect(ContinuousClock.now - start < .seconds(2))
    }
}

extension CatalogMatcherTests {
    /// Fails with a plain string sort, which puts 2.1.9 after 2.1.10.
    @Test func theNewestVersionsAreKept() async throws {
        let home = try TemporaryDirectory()
        for version in ["2.1.9", "2.1.10", "2.1.8"] { try home.file(".local/share/claude/versions/\(version)", size: 5000) }
        try home.file(".local/share/claude/versions/bundles/x", size: 5000)
        let rule = CleanupRule(
            id: "versions", title: "", category: .developer, safety: .review, paths: ["~/.local/share/claude/versions/[0-9]*"], minimumAgeDays: nil, note: "", keepNewest: 2
        )
        let cleaner = Cleaner(catalog: CleanupCatalog(version: 1, rules: [rule]), home: home.url, processes: { _ in ProcessSnapshot(apps: [], openFiles: []) },
                              now: { Date().addingTimeInterval(365 * 86_400) })
        var items: [CleanupItem] = []
        for try await item in cleaner.scan() { items.append(item) }

        #expect(items.filter(\.canClean).map(\.url.lastPathComponent) == ["2.1.8"])
        // The same answer for one path on its own.
        let kept = home.url.appendingPathComponent(".local/share/claude/versions/2.1.9")
        #expect(try await cleaner.items(at: [kept])[kept]?.canClean == false)
    }
}
