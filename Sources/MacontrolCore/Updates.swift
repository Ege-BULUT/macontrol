import Foundation

/// A release's number, such as 0.3.1. Numbers only: a candidate (0.4.0-rc.1) is never offered.
public struct ReleaseNumber: Comparable, Codable, Sendable, CustomStringConvertible {
    let parts: [Int]

    public init?(_ text: some StringProtocol) {
        let parts = text.split(separator: ".", omittingEmptySubsequences: false).map { part in
            part.allSatisfy { $0.isASCII && $0.isNumber } ? Int(part) : nil
        }
        guard parts.count == 3, !parts.contains(nil) else { return nil }
        self.parts = parts.compactMap { $0 }
    }

    public var description: String { parts.map(String.init).joined(separator: ".") }

    public static func < (one: ReleaseNumber, other: ReleaseNumber) -> Bool { one.parts.lexicographicallyPrecedes(other.parts) }
}

/// A newer release, and where its file is.
public struct AvailableUpdate: Equatable, Codable, Sendable {
    public let version: ReleaseNumber
    public let file: URL
    public let size: Int
    /// What changed, for a browser.
    public let page: URL

    public init(version: ReleaseNumber, file: URL, size: Int, page: URL) {
        self.version = version
        self.file = file
        self.size = size
        self.page = page
    }
}

/// The list of releases on GitHub, the one address macontrol reads from. The request says nothing about the computer.
public enum UpdateFeed {
    public static let address = URL(string: "https://api.github.com/repos/Ege-BULUT/macontrol/releases?per_page=30")!
    static let files = "https://github.com/Ege-BULUT/macontrol/releases/download/"
    static let pages = "https://github.com/Ege-BULUT/macontrol/releases/tag/"

    private struct Release: Decodable {
        struct Asset: Decodable {
            var name: String
            var size: Int
            var browser_download_url: String
        }
        var tag_name: String
        var draft: Bool
        var prerelease: Bool
        var assets: [Asset]
    }

    /// The newest release after `current` that has the file `name` gives for it. Android's have tags of their own
    /// (`android-v0.4.0`), which are no number here. Nil also when an address leads anywhere but to this project's releases:
    /// the signature decides what gets installed, but nothing else should be fetched in the first place.
    public static func newest(in data: Data, after current: ReleaseNumber, file name: (ReleaseNumber) -> String) throws -> AvailableUpdate? {
        try JSONDecoder().decode([Release].self, from: data).compactMap { release -> AvailableUpdate? in
            guard !release.draft, !release.prerelease, release.tag_name.hasPrefix("v"),
                  let version = ReleaseNumber(release.tag_name.dropFirst()), version > current,
                  let asset = release.assets.first(where: { $0.name == name(version) }),
                  asset.browser_download_url == files + release.tag_name + "/" + asset.name,
                  let file = URL(string: asset.browser_download_url), let page = URL(string: pages + release.tag_name)
            else { return nil }
            return AvailableUpdate(version: version, file: file, size: asset.size, page: page)
        }.max { $0.version < $1.version }
    }
}
