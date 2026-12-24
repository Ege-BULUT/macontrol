import Foundation
import MacontrolCore

/// Asks the user on their phone through OpenCommunicate, only when their rules file names a recipient.
///
/// macontrol sends the question and reads the answer itself, so an agent cannot report an approval nobody gave.
/// Names and sizes leave this Mac, in the user's own encrypted chat; paths and the agent's reasons do not.
public struct PhoneQuestion: Sendable {
    public enum Answer: Sendable, Hashable { case approved, declined, none }

    static let approve = "Move to \(Here.trash)"
    static let decline = "Don't"
    /// `(phone, message, timeout)` to the JSON opencom prints, nil when nobody answered.
    var send: @Sendable (AgentRules.Phone, String, Int) async throws -> Data?

    /// `path` finds node for opencom; `mctl` drops the shell's own PATH at launch.
    public init(path: String = "") {
        send = { try await Self.run($0, message: $1, timeout: $2, path: path) }
    }

    init(send: @escaping @Sendable (AgentRules.Phone, String, Int) async throws -> Data?) {
        self.send = send
    }

    public func ask(about session: AgentSession, phone: AgentRules.Phone, timeout: Int) async throws -> Answer {
        guard let data = try await send(phone, Self.message(for: session), timeout) else { return .none }
        // `choice` counts from 0; a written answer has none, and is not a yes.
        struct Reply: Decodable { var choice: Int? }
        return try JSONDecoder().decode(Reply.self, from: data).choice == 0 ? .approved : .declined
    }

    static func message(for session: AgentSession) -> String {
        let items = session.chosen
        var lines = ["\(session.agent) wants to move \(items.count) item\(items.count == 1 ? "" : "s") (\(session.chosenBytes.formattedBytes)) to the \(Here.trash) on your \(Here.computer):"]
        lines += items.prefix(12).map { "- \($0.name) (\($0.ruleTitle ?? "not in the catalog"), \($0.bytes.formattedBytes))" }
        if items.count > 12 { lines.append("- and \(items.count - 12) more") }
        lines.append("You can put them back from History until the \(Here.trash) is emptied.")
        return lines.map(\.printable).joined(separator: "\n")
    }

    static func arguments(_ phone: AgentRules.Phone, message: String, timeout: Int) -> [String] {
        ["send", phone.recipient, message, "--choice", approve, "--choice", decline, "--wait", "--json", "--timeout", String(timeout)]
    }

    /// The one tool AgentKit starts: the path from the user's rules file, an argument array, no shell.
    static func run(_ phone: AgentRules.Phone, message: String, timeout: Int, path: String) async throws -> Data? {
        #if os(Windows)
        // There opencom is a .cmd file, and cmd.exe would read file names in the message as commands.
        throw AgentError.usage("Asking on a phone does not work on Windows yet. The user can decide in mctl tui.")
        #else
        let process = Process()
        process.executableURL = phone.executable
        process.arguments = arguments(phone, message: message, timeout: timeout)
        var environment = ProcessInfo.processInfo.environment
        environment["OPENCOM_HOME"] = phone.home.path
        // opencom is a Node script, and node is usually installed beside it.
        environment["PATH"] = [phone.executable.deletingLastPathComponent().path, path, environment["PATH"] ?? ""].filter { !$0.isEmpty }.joined(separator: ":")
        process.environment = environment
        let output = Pipe()
        process.standardOutput = output
        process.standardInput = FileHandle.nullDevice
        return try await withCheckedThrowingContinuation { continuation in
            // One short JSON line, well inside the pipe's buffer, so reading after the exit cannot stall it.
            process.terminationHandler = { finished in
                let data = output.fileHandleForReading.readDataToEndOfFile()
                continuation.resume(returning: finished.terminationStatus == 0 ? data : nil)
            }
            do {
                try process.run()
            } catch {
                process.terminationHandler = nil
                continuation.resume(throwing: error)
            }
        }
        #endif
    }
}
