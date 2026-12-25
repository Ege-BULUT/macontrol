#if os(macOS)
import Darwin
#endif
import Foundation
import MacontrolCore

/// Sessions as files, `<id>.json` in a 0700 folder. Every change is read, changed and written under one lock, so a
/// checkbox in the app and an agent adding an item never undo each other.
// ponytail: readers poll once a second and old sessions stay on disk (a few KB each). File events and a cleanup in
// Safety when either is felt.
public struct SessionStore: Sendable {
    public let folder: URL

    public init(folder: URL = SessionStore.defaultFolder) {
        self.folder = folder
    }

    public static var defaultFolder: URL {
        Here.folder.appendingPathComponent("sessions")
    }

    public func save(_ session: AgentSession) throws {
        try locked { try write(session) }
    }

    public func load(_ id: String) throws -> AgentSession {
        guard AgentSession.isValid(id: id), let data = try? retryingWhileInUse({ try Data(contentsOf: url(id)) }),
              let session = try? Self.decoder.decode(AgentSession.self, from: data), session.id == id
        else { throw AgentError.noSuchSession(id) }
        return session
    }

    /// Newest first. Files that do not read as a session are left out.
    public func all() -> [AgentSession] {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        return names.filter { $0.hasSuffix(".json") }
            .compactMap { try? load(String($0.dropLast(5))) }
            .sorted { $0.updated > $1.updated }
    }

    /// Changes a session in place. With `revision`, only if it is still the one the caller looked at.
    @discardableResult
    /// `seen`: the plan as a person saw it. A program that writes the file itself need not raise the revision, so the
    /// items count too.
    public func update(_ id: String, seen: AgentSession? = nil, _ change: (inout AgentSession) throws -> Void) throws -> AgentSession {
        try locked {
            var session = try load(id)
            if let seen, seen.revision != session.revision || seen.items != session.items { throw AgentError.changed }
            try change(&session)
            session.revision += 1
            session.updated = Date()
            try write(session)
            return session
        }
    }

    private func url(_ id: String) -> URL { folder.appendingPathComponent(id + ".json") }

    private func write(_ session: AgentSession) throws {
        guard AgentSession.isValid(id: session.id) else { throw AgentError.noSuchSession(session.id) }
        let data = try Self.encoder.encode(session)
        try retryingWhileInUse { try data.write(to: url(session.id), options: .atomic) }
    }

    private func locked<T>(_ work: () throws -> T) throws -> T {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        #if os(Windows)
        return try withFileLock(folder.appendingPathComponent(".lock"), work)
        #else
        let fd = open(folder.appendingPathComponent(".lock").path, O_RDWR | O_CREAT | O_NOFOLLOW | O_CLOEXEC, 0o600)
        guard fd >= 0 else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
        defer { close(fd) }
        guard flock(fd, LOCK_EX) == 0 else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
        return try work()
        #endif
    }

    static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes, .prettyPrinted]
        return encoder
    }()

    static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()
}
