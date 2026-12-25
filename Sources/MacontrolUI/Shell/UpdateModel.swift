import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import MacontrolCore
import Observation
import Safety

/// Looks at every start, and once a day after that, whether there is a newer macontrol, and installs it when the user presses the button. Nothing else
/// can: no command and no agent reaches `install()` (docs/AGENT-ACCESS.md).
@Observable
public final class UpdateModel {
    /// What it needs from outside, so a test needs no network and replaces nothing.
    struct Source {
        var releases: () async throws -> Data
        var install: (AvailableUpdate) async throws -> Void
        /// Starts the new version in the place of this one.
        var restart: () -> Void
    }

    private struct Memory: Codable {
        var checkedAt: Date?
        var isOff = false
        var found: AvailableUpdate?
    }

    static let interval: TimeInterval = 24 * 60 * 60

    public let current: ReleaseNumber?
    public private(set) var isChecking = false
    public private(set) var isInstalling = false
    /// The new version is in its place, and runs from the next start.
    public private(set) var isInstalled = false
    /// Why the last check or the last installation came to nothing.
    public private(set) var problem: String?
    /// Not remembered: every start looks once, whenever the last look was.
    private var hasLooked = false
    private var memory: Memory { didSet { remember() } }
    private let store: URL?
    private let source: Source?
    private let fileName: (ReleaseNumber) -> String

    init(current: ReleaseNumber? = nil, store: URL? = nil, source: Source? = nil, fileName: @escaping (ReleaseNumber) -> String = { "Macontrol-\($0).zip" }) {
        self.current = current
        self.store = store
        self.source = source
        self.fileName = fileName
        memory = store.flatMap { try? Data(contentsOf: $0) }.flatMap { try? JSONDecoder().decode(Memory.self, from: $0) } ?? Memory()
    }

    private func remember() {
        guard let store, let data = try? JSONEncoder().encode(memory) else { return }
        try? FileManager.default.createDirectory(at: store.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: store, options: .atomic)
    }

    /// A build that is no release has no number to compare, and looks nowhere.
    public var canCheck: Bool { current != nil && source != nil }

    public var isOn: Bool {
        get { canCheck && !memory.isOff }
        set { memory.isOff = !newValue }
    }

    public var checkedAt: Date? { memory.checkedAt }

    public var available: AvailableUpdate? {
        guard let current, let found = memory.found, found.version > current else { return nil }
        return found
    }

    /// Runs as long as the window: a Mac that stays on for weeks looks every day too.
    func follow() async {
        while !Task.isCancelled {
            if isOn, !hasLooked || isDue(Date()) {
                hasLooked = true
                await check()
            }
            try? await Task.sleep(for: .seconds(60 * 60))
        }
    }

    /// A clock that was set back makes it due as well, or it could stay quiet for years.
    func isDue(_ now: Date) -> Bool {
        guard let checkedAt = memory.checkedAt else { return true }
        return !(0..<Self.interval).contains(now.timeIntervalSince(checkedAt))
    }

    public func check() async {
        guard let current, let source, !isChecking, !isInstalling else { return }
        isChecking = true
        defer { isChecking = false }
        problem = nil
        // Before the answer: without a network it tries again at the next start or tomorrow, not every hour.
        memory.checkedAt = Date()
        do {
            memory.found = try UpdateFeed.newest(in: await source.releases(), after: current, file: fileName)
        } catch {
            problem = "Could not read the list of releases."
        }
    }

    public func install() async {
        guard let available, let source, !isInstalling, !isInstalled else { return }
        isInstalling = true
        defer { isInstalling = false }
        problem = nil
        do {
            try await source.install(available)
            isInstalled = true
            source.restart()
        } catch {
            problem = Self.words(for: error)
        }
    }

    static func words(for error: any Error) -> String {
        switch error as? AppReplacement.Failure {
        case .notOurs, .wrongVersion: "The download is not signed as macontrol, so it was not installed."
        case .notUnpacked: "The download could not be unpacked."
        #if os(macOS)
        case .notReplaced: "macOS did not let macontrol change its own app. Is it in the Applications folder?"
        #else
        case .notReplaced(let why): "macontrol could not change its own folder. \(why)"
        #endif
        case nil: "The download did not finish."
        }
    }
}

extension UpdateModel {
    /// Looks nowhere: demo data, and `mctl`.
    public static func none() -> UpdateModel { UpdateModel() }

    /// A newer version that is not there, for the pictures. Its button downloads nothing.
    static func demo() -> UpdateModel {
        let model = UpdateModel(current: ReleaseNumber("0.4.0"), source: Source(releases: { Data("[]".utf8) }, install: { _ in }, restart: {}))
        // It would look again, and find nothing.
        model.hasLooked = true
        model.memory = Memory(checkedAt: Date(), found: AvailableUpdate(
            version: ReleaseNumber("0.5.0")!, file: UpdateFeed.address, size: 7_900_000, page: UpdateFeed.address
        ))
        return model
    }

    /// Names macontrol and nothing else: by default the system adds its own version, and the user's languages.
    static let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpAdditionalHeaders = ["User-Agent": "macontrol", "Accept-Language": "en"]
        configuration.timeoutIntervalForRequest = 30
        return URLSession(configuration: configuration)
    }()

    static func releases() async throws -> Data {
        let (data, response) = try await session.data(from: UpdateFeed.address)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return data
    }

    /// What macontrol remembers about updates, beside its journal.
    static var store: URL { Here.folder.appendingPathComponent("updates.json") }

    private static func download(_ address: URL) async throws -> URL {
        let (file, response) = try await session.download(from: address)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return file
    }

    #if os(macOS)
    static func live(store: URL? = store, restart: @escaping @MainActor () -> Void = { AccessModel.restart() }) -> UpdateModel {
        // The app's own number. A build that swift runs has no bundle around it, so it never looks.
        let app = Bundle.main.bundleURL
        let number = app.pathExtension == "app" ? Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String : nil
        return UpdateModel(current: number.flatMap { ReleaseNumber($0) }, store: store, source: Source(
            releases: releases,
            install: { update in
                guard let requirement = AppReplacement.ownRequirement() else { throw AppReplacement.Failure.notOurs }
                let file = try await download(update.file)
                // Off the main actor: unpacking and hashing take a second or two.
                try await Task.detached { try AppReplacement.install(file, over: app, version: update.version, requirement: requirement) }.value
            },
            restart: restart
        ))
    }
    #else
    /// The number scripts/package-windows.ps1 put beside mctl.exe. Any other build has none.
    public static let ownVersion = try? String(contentsOf: folder.appendingPathComponent("version.txt"), encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines)
    private static let folder = (Bundle.main.executableURL ?? Bundle.main.bundleURL).deletingLastPathComponent()

    /// Nothing starts the new version: the user does, in the same terminal.
    static func live() -> UpdateModel {
        let folder = folder
        return UpdateModel(current: ownVersion.flatMap { ReleaseNumber($0) }, store: store, source: Source(
            releases: releases,
            install: { update in
                let file = try await download(update.file), signature = try Data(contentsOf: await download(update.file.appendingPathExtension("sig")))
                try await Task.detached { try AppReplacement.install(file, signature: signature, over: folder, version: update.version) }.value
            },
            restart: {}
        ), fileName: { "mctl-\($0)-windows-x86_64.zip" })
    }
    #endif
}
