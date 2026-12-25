import Darwin
import Foundation

/// Runs `/bin/launchctl` with an argument array, never through a shell, and returns its exit status or what it prints.
/// This file is the only place in macontrol allowed to launch a process (SafetyTests/SinkAuditTests).
/// Tests inject their own runner, so they never talk to launchd.
public struct LaunchctlRunner: Sendable {
    public var run: @Sendable (_ arguments: [String]) async throws -> Int32
    /// Only for questions. Empty when nobody asks.
    public var output: @Sendable (_ arguments: [String]) async throws -> String

    public init(
        run: @escaping @Sendable (_ arguments: [String]) async throws -> Int32,
        output: @escaping @Sendable (_ arguments: [String]) async throws -> String = { _ in "" }
    ) {
        self.run = run
        self.output = output
    }

    public static let system = LaunchctlRunner { arguments in
        try await withCheckedThrowingContinuation { continuation in
            let process = launchctl(arguments)
            process.terminationHandler = { continuation.resume(returning: $0.terminationStatus) }
            do {
                try process.run()
            } catch {
                continuation.resume(throwing: error)
            }
        }
    } output: { arguments in
        try await withCheckedThrowingContinuation { continuation in
            // Reading blocks until launchctl ends, so not on the cooperative pool.
            DispatchQueue.global().async {
                let process = launchctl(arguments), pipe = Pipe()
                process.standardOutput = pipe
                do {
                    try process.run()
                    let text = String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
                    process.waitUntilExit()
                    continuation.resume(returning: text)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    private static func launchctl(_ arguments: [String]) -> Process {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/launchctl")
        process.arguments = arguments
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        return process
    }
}

enum Launchd {
    /// launchctl's status when no such service is loaded (ESRCH): there is nothing to stop.
    static let notLoaded: Int32 = 3
    /// Its status when the job was told to stop and has not ended yet (EINPROGRESS).
    static let stillStopping: Int32 = 36

    /// Stops the user's job with exactly this label. No wildcard, no pattern, no kill (F-0023, F-0067).
    static func bootout(label: String, runner: LaunchctlRunner, uid: uid_t = getuid()) async throws {
        guard !label.isEmpty, !label.contains("/") else {
            throw UninstallError.bootoutFailed(label: label, status: -1)
        }
        let status = try await runner.run(["bootout", "gui/\(uid)/\(label)"])
        guard status == 0 || status == notLoaded else {
            throw UninstallError.bootoutFailed(label: label, status: status)
        }
    }
}
