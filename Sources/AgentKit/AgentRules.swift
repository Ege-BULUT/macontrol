import Cleaner
import Foundation
import MacontrolCore

/// The user's standing answers for agents: a text file, one rule per line.
///
///     never ~/projects             nothing in this folder, whoever approves
///     never xcode-derived-data     nothing this catalog rule finds
///     ask   user-app-caches        ask me, even though it is Safe
///     allow claude-old-versions    don't ask me about this Review rule
///     opencom ege#7779 home=~/.opencommunicate-mac bin=~/bin/opencom
///
/// Agents read it through `mctl rules`; no command writes it. A line that is not understood stops every agent
/// removal: skipping it could drop a "never".
public struct AgentRules: Sendable, Hashable {
    public struct Phone: Sendable, Hashable {
        public var recipient: String
        public var home: URL
        public var executable: URL
    }

    public enum Verdict: Sendable, Hashable {
        /// The agent may move it to the Trash by itself.
        case agent
        /// A person has to approve it, and why.
        case person(String)
        case never(String)
    }

    public private(set) var never: [String] = []
    public private(set) var ask: [String] = []
    public private(set) var allow: [String] = []
    public private(set) var phone: Phone?
    public private(set) var problems: [String] = []
    private let home: URL

    public static var defaultURL: URL {
        Here.folder.appendingPathComponent("rules.txt")
    }

    /// What a new rules file starts with: only comments, so it changes nothing.
    public static let template = """
    # What agents may do on this \(Here.computer) through macontrol. One rule per line; # starts a comment.
    # Without rules: agents move Safe items to the \(Here.trash) by themselves and ask you about the rest.
    #
    # never ~/projects            nothing in this folder, even if you approve it by mistake
    # ask user-app-caches         always ask me about this catalog rule
    # allow claude-old-versions   don't ask me about this Review rule
    # opencom name#1234 home=~/.opencommunicate-mac bin=<what "which opencom" prints>
    #                             let agents ask me on my phone (mctl ask)
    #
    # Rule names: mctl clean

    """

    public static func load(
        from url: URL = AgentRules.defaultURL, catalog: CleanupCatalog, home: URL = FileManager.default.homeDirectoryForCurrentUser
    ) -> AgentRules {
        do {
            return AgentRules(text: try retryingWhileInUse { try String(contentsOf: url, encoding: .utf8) }, catalog: catalog, home: home)
        } catch CocoaError.fileReadNoSuchFile {
            return AgentRules(text: "", catalog: catalog, home: home)
        } catch {
            // Unreadable is not empty: it may hold a "never".
            var rules = AgentRules(text: "", catalog: catalog, home: home)
            rules.problems = ["it could not be read (\(error.localizedDescription))"]
            return rules
        }
    }

    public init(text: String, catalog: CleanupCatalog, home: URL = FileManager.default.homeDirectoryForCurrentUser) {
        self.home = home
        let safety = Dictionary(catalog.rules.map { ($0.id, $0.safety) }, uniquingKeysWith: { first, _ in first })
        for (index, raw) in text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline).enumerated() {
            // A comment starts a line or follows a space: "#" also appears in names (ege#7779).
            let line = raw.replacing(/(^|\s)#.*/, with: "").trimmingCharacters(in: .whitespacesAndNewlines)
            if line.isEmpty { continue }
            let words = line.split(maxSplits: 1, whereSeparator: \.isWhitespace).map(String.init)
            var subject = words.count == 2 ? words[1].trimmingCharacters(in: .whitespaces) : ""
            #if os(Windows)
            subject = subject.replacingOccurrences(of: "\\", with: "/")
            #endif
            func problem(_ text: String) { problems.append("line \(index + 1): \(text)") }
            let isPath = Here.isAbsolute(subject) || subject.hasPrefix("~/") || subject == "~"
            switch words[0] {
            case "never", "ask":
                guard isPath || safety[subject] != nil else { problem("\"\(subject)\" is not a folder or a rule name"); continue }
                let entry = isPath ? Self.canonical(expand(subject)) : subject
                if words[0] == "never" { never.append(entry) } else { ask.append(entry) }
            case "allow":
                switch safety[subject] {
                case nil: problem("allow takes a rule name, not \"\(subject)\"")
                case .manual?: problem("\(subject) is Manual: it is never cleaned")
                default: allow.append(subject)
                }
            case "opencom":
                if let phone = phone(subject) { self.phone = phone } else { problem("opencom needs name#1234 home=<folder> bin=<path>") }
            default:
                problem("\"\(words[0])\" is not never, ask, allow or opencom")
            }
        }
    }

    public func verdict(path: String, rule: String?, safety: SafetyLevel, caution: String? = nil) -> Verdict {
        if let problem = problems.first { return .never("Your rules file has a problem: \(problem)") }
        let target = Self.canonical(URL(fileURLWithPath: path))
        // Either way round: a folder that holds a "never" folder would take it along.
        if let hit = never.first(where: { $0 == rule || Self.contains($0, target) || Self.contains(target, $0) }) {
            return .never("Your rules say never: \(hit)")
        }
        if safety == .manual { return .never("Manual: remove it yourself in \(Here.fileManager)") }
        if let hit = ask.first(where: { $0 == rule || Self.contains($0, target) || Self.contains(target, $0) }) {
            return .person("Your rules say ask: \(hit)")
        }
        guard let rule else { return .person("Not in macontrol's catalog") }
        if allow.contains(rule) { return .agent }
        if safety != .safe { return .person("Review: look before it goes") }
        return caution.map { .person($0) } ?? .agent
    }

    private func phone(_ subject: String) -> Phone? {
        let words = subject.split(whereSeparator: \.isWhitespace).map(String.init)
        func value(_ key: String) -> URL? {
            words.first { $0.hasPrefix(key + "=") }.map { expand(String($0.dropFirst(key.count + 1))) }
        }
        guard let recipient = words.first, recipient.wholeMatch(of: /[^\s\-=][^\s=]*#\d+/) != nil,
              let home = value("home"), let executable = value("bin") else { return nil }
        return Phone(recipient: recipient, home: home, executable: executable)
    }

    private func expand(_ path: String) -> URL {
        path == "~" ? home : path.hasPrefix("~/") ? home.appendingPathComponent(String(path.dropFirst(2))) : URL(fileURLWithPath: path)
    }

    private static func contains(_ folder: String, _ path: String) -> Bool {
        guard Here.isAbsolute(folder) else { return false }
        return path == folder || path.hasPrefix(folder.hasSuffix("/") ? folder : folder + "/")
    }

    /// One spelling per place: links resolved as far as the path exists, the Data volume's own prefix dropped, case
    /// ignored as the disk does.
    static func canonical(_ url: URL) -> String {
        var path = url.standardizedFileURL.path
        var rest: [String] = []
        while path != "/", !path.parentPath.isEmpty, !FileManager.default.fileExists(atPath: path) {
            rest.insert(path.lastPathPart, at: 0)
            path = path.parentPath
        }
        #if os(Windows)
        path = (try? WindowsFile(path, followingLinks: true).path()) ?? path
        #else
        if let real = realpath(path, nil) {
            path = String(cString: real)
            free(real)
        }
        #endif
        for name in rest { path += (path.hasSuffix("/") ? "" : "/") + name }
        let data = "/System/Volumes/Data/"
        if path.hasPrefix(data) { path = "/" + path.dropFirst(data.count) }
        return path.precomposedStringWithCanonicalMapping.lowercased()
    }
}
