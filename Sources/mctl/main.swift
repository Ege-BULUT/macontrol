import AgentKit
import Cleaner
import Foundation
import MacontrolCore
import MacontrolUI
import Safety
import ScanEngine

// mctl: macontrol for agents and terminals. What it may do, and what only a person can: docs/AGENT-ACCESS.md.
let shell = ProcessInfo.processInfo.environment
#if os(Windows)
prepareConsole()
#else
PrivilegedLauncher.scrubEnvironment()
#endif

#if os(Windows)
let version = UpdateModel.ownVersion ?? "dev"
#else
let version = Bundle.enclosingApp.flatMap(Bundle.init(url:))?.infoDictionary?["CFBundleShortVersionString"] as? String ?? "dev"
#endif
var words = Array(CommandLine.arguments.dropFirst())
let wantsJSON = words.contains("--json")
words.removeAll { $0 == "--json" }

func fail(_ message: String, code: Int32) -> Never {
    if wantsJSON {
        FileHandle.standardOutput.write(JSON.object(["error": .string(message)]).data(pretty: true) + Data([0x0A]))
    } else {
        FileHandle.standardError.write(Data("mctl: \(message.printable)\n".utf8))
    }
    exit(code)
}

let service: AgentService
do {
    service = AgentService(cleaner: Cleaner(catalog: try CleanupCatalog.bundled()))
} catch {
    fail("its catalog could not be read: \(error.localizedDescription)", code: 1)
}
let commands = Commands(service: service, phone: PhoneQuestion(path: shell["PATH"] ?? "")).all
let name = words.isEmpty ? "help" : words.removeFirst()

switch name {
case "help", "--help", "-h":
    if let command = commands.first(where: { $0.name == words.first }) {
        print(command.help)
    } else {
        let width = commands.map(\.name.count).max()! + 2
        let list = commands.map { "  \($0.name.padding(toLength: width, withPad: " ", startingAt: 0))\($0.summary.prefix { $0 != "." })" }
        print((["macontrol for agents and terminals. Everything goes to the \(Here.trash); nothing is deleted.", ""] + list + [
            "  " + "tui".padding(toLength: width, withPad: " ", startingAt: 0) + "The app in your terminal; mctl tui <session> opens a plan",
            "  " + "mcp".padding(toLength: width, withPad: " ", startingAt: 0) + "Serve these commands to an MCP client over stdio", "",
            "Add --json for machine-readable output. mctl help <command> explains one.",
        ]).joined(separator: "\n"))
    }
case "version", "--version":
    print(version)
case "mcp":
    try await MCPServer(commands: commands, version: version).run()
case "tui":
    #if os(Windows)
    let trueColor = true
    #else
    let trueColor = ["truecolor", "24bit"].contains(shell["COLORTERM"] ?? "")
    #endif
    if let problem = await TerminalApp.run(session: words.first, service: service, trueColor: trueColor) { fail(problem, code: 1) }
default:
    guard let command = commands.first(where: { $0.name == name }) else { fail("There is no command \"\(name)\". See mctl help.", code: 64) }
    do {
        let arguments = try command.parse(words)
        try command.validate(arguments)
        let output = try await command.run(arguments)
        if wantsJSON {
            FileHandle.standardOutput.write(output.json.data(pretty: true) + Data([0x0A]))
        } else {
            print(output.text)
        }
        exit(output.exitCode)
    } catch let error as AgentError {
        if case .usage = error { fail(error.localizedDescription, code: 64) }
        fail(error.localizedDescription, code: 1)
    } catch {
        fail(error.localizedDescription, code: 1)
    }
}
