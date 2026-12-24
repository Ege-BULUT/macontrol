import AgentKit
import Foundation

/// One thing `mctl` can do. The same table makes the command line, its help and the MCP tools, so they cannot differ.
struct Command: Sendable {
    struct Parameter: Sendable {
        enum Kind: Sendable { case string, int, flag, list, items }
        var name: String
        var kind: Kind = .string
        var help: String
        var isPositional = false
        var isRequired = false
    }

    struct Output: Sendable {
        var json: JSON
        var text: String
        var exitCode: Int32 = 0
    }

    typealias Arguments = [String: JSON]

    var name: String
    var summary: String
    var parameters: [Parameter] = []
    /// Changes no file but macontrol's own notes (sessions, growth history).
    var isReadOnly = true
    /// Offered to MCP clients too.
    var isTool = true
    var run: @Sendable (Arguments) async throws -> Output

    /// `["scan", "~/x", "--limit", "5"]` without the name, as the same arguments an MCP client sends.
    func parse(_ words: [String]) throws -> Arguments {
        var arguments: Arguments = [:]
        var positional = parameters.filter(\.isPositional)[...]
        var rest = words[...]
        var literal = false
        while let word = rest.popFirst() {
            if !literal, word == "--" { literal = true; continue }
            guard !literal, word.hasPrefix("--") else {
                guard let parameter = positional.popFirst() else { throw AgentError.usage("Unexpected \"\(word)\". See mctl help \(name).") }
                arguments[parameter.name] = .string(word)
                continue
            }
            let parts = word.dropFirst(2).split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false).map(String.init)
            func value() throws -> String {
                if parts.count == 2 { return parts[1] }
                guard let next = rest.popFirst() else { throw AgentError.usage("--\(parts[0]) needs a value.") }
                return next
            }
            // `--path A --copy-of B --reason "..."`, repeated: one item each.
            if parameters.contains(where: { $0.kind == .items }), let field = ["path": "path", "reason": "reason", "copy-of": "copyOf"][parts[0]] {
                var items = arguments["items"]?.array ?? []
                if field == "path" {
                    items.append(.object(["path": .string(try value())]))
                } else {
                    guard case .object(var last)? = items.popLast(), last[field] == nil else { throw AgentError.usage("--\(parts[0]) goes after the --path it belongs to.") }
                    last[field] = .string(try value())
                    items.append(.object(last))
                }
                arguments["items"] = .array(items)
                continue
            }
            guard let parameter = parameters.first(where: { $0.name == parts[0] && $0.kind != .items }) else {
                throw AgentError.usage("There is no --\(parts[0]). See mctl help \(name).")
            }
            switch parameter.kind {
            case .flag: arguments[parameter.name] = .bool(true)
            case .int:
                guard let number = Int(try value()) else { throw AgentError.usage("--\(parameter.name) needs a number.") }
                arguments[parameter.name] = .int(number)
            case .list: arguments[parameter.name] = .array((arguments[parameter.name]?.array ?? []) + [.string(try value())])
            case .string, .items: arguments[parameter.name] = .string(try value())
            }
        }
        return arguments
    }

    /// Checks what the command line and MCP clients send alike.
    func validate(_ arguments: Arguments) throws {
        for parameter in parameters where parameter.isRequired && arguments[parameter.name] == nil {
            throw AgentError.usage("\(name) needs \(parameter.name): \(parameter.help)")
        }
        for (key, value) in arguments {
            guard let parameter = parameters.first(where: { $0.name == key }) else { throw AgentError.usage("\(name) has no \(key).") }
            let fits = switch parameter.kind {
            case .string: value.string != nil
            case .int: value.int != nil
            case .flag: value.bool != nil
            case .list: value.array?.allSatisfy { $0.string != nil } == true
            // A "copyOf" of another type, or a misspelled one, must not pass for none: the check it asks for would be skipped.
            case .items: value.array?.allSatisfy { item in
                guard case .object(let fields) = item else { return false }
                return fields["path"] != nil && fields.allSatisfy { ["path", "reason", "copyOf"].contains($0.key) && $0.value.string != nil }
            } == true
            }
            guard fits else { throw AgentError.usage("\(key) has the wrong type.") }
        }
    }

    var usage: String {
        let words = parameters.map { parameter in
            if parameter.kind == .items { return "[--path <path> --reason <why> [--copy-of <path>]]..." }
            let word = parameter.isPositional ? "<\(parameter.name)>" : parameter.kind == .flag ? "--\(parameter.name)" : "--\(parameter.name) <\(parameter.kind == .int ? "n" : "text")>"
            return parameter.isRequired ? word : "[\(word)]" + (parameter.kind == .list ? "..." : "")
        }
        return (["mctl", name] + words).joined(separator: " ")
    }

    var help: String {
        let width = (parameters.map(\.name.count).max() ?? 0) + 2
        let lines = parameters.map { "  \($0.name.padding(toLength: width, withPad: " ", startingAt: 0))\($0.help)" }
        return ([usage, "", summary] + (lines.isEmpty ? [] : [""] + lines)).joined(separator: "\n")
    }

    /// The MCP tool definition.
    var tool: JSON {
        var properties: [String: JSON] = [:]
        for parameter in parameters {
            var schema: [String: JSON] = ["description": .string(parameter.help)]
            switch parameter.kind {
            case .string: schema["type"] = .string("string")
            case .int: schema["type"] = .string("integer")
            case .flag: schema["type"] = .string("boolean")
            case .list:
                schema["type"] = .string("array")
                schema["items"] = .object(["type": .string("string")])
            case .items:
                schema["type"] = .string("array")
                schema["items"] = .object([
                    "type": .string("object"), "additionalProperties": .bool(false), "required": .array([.string("path"), .string("reason")]),
                    "properties": .object([
                        "path": .object(["type": .string("string")]), "reason": .object(["type": .string("string")]),
                        "copyOf": .object(["type": .string("string"), "description": .string("For a duplicate: the file with the same bytes that stays. This one moves only if both are still the same.")]),
                    ]),
                ])
            }
            properties[parameter.name] = .object(schema)
        }
        return .object([
            "name": .string(name.replacingOccurrences(of: "-", with: "_")),
            "description": .string(summary),
            "inputSchema": .object([
                "type": .string("object"), "properties": .object(properties),
                "required": .array(parameters.filter(\.isRequired).map { .string($0.name) }), "additionalProperties": .bool(false),
            ]),
            "annotations": .object(["readOnlyHint": .bool(isReadOnly), "destructiveHint": .bool(!isReadOnly), "openWorldHint": .bool(name == "ask")]),
        ])
    }
}
