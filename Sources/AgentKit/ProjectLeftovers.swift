import Foundation
import MacontrolCore

/// Build output, dependencies and git worktrees that agents leave in project folders. Found by the file next to them
/// that says what they are, never by name alone: a folder called `target` is only Cargo's beside a Cargo.toml.
/// Never Safe: they sit among the user's own files, so a person always approves them.
public struct ProjectLeftover: Sendable, Hashable, Codable {
    public enum Kind: String, Sendable, Codable, CaseIterable {
        case nodeModules, webBuild, cargoTarget, swiftBuild, pythonEnvironment, pods, worktree
    }

    public var path: String
    public var kind: Kind
    public var bytes: UInt64

    static let markers: [(kind: Kind, names: Set<String>, beside: String)] = [
        (.nodeModules, ["node_modules"], "package.json"),
        (.webBuild, [".next", ".nuxt", ".turbo", ".svelte-kit", ".parcel-cache"], "package.json"),
        (.cargoTarget, ["target"], "Cargo.toml"),
        (.swiftBuild, [".build"], "Package.swift"),
        (.pods, ["Pods"], "Podfile"),
    ]

    /// Largest first. The outermost match only: a node_modules inside a node_modules goes with it.
    public static func find(in tree: ScanTree, atLeast minimum: UInt64 = 1_000_000) -> [ProjectLeftover] {
        var found: [ProjectLeftover] = []
        var stack = [ScanTree.root]
        while let folder = stack.popLast() {
            let children = tree.children(of: folder)
            let names = Set(children.map(tree.name(of:)))
            for child in children where tree.flags(of: child).contains(.directory) && tree.allocatedSize(of: child) >= minimum {
                let url = tree.url(of: child)
                if let kind = kind(of: tree.name(of: child), beside: names) ?? kind(inside: child, tree, url) {
                    found.append(ProjectLeftover(path: url.path, kind: kind, bytes: tree.allocatedSize(of: child)))
                } else if !tree.flags(of: child).contains(.package) {
                    stack.append(child)
                }
            }
        }
        return found.sorted { $0.bytes > $1.bytes }
    }

    /// What a single path is, for a plan that names it.
    public static func kind(at url: URL) -> Kind? {
        func names(_ folder: URL) -> Set<String> { Set((try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []) }
        if let kind = kind(of: url.lastPathComponent, beside: names(url.deletingLastPathComponent())) { return kind }
        let inside = names(url)
        if inside.contains("pyvenv.cfg") { return .pythonEnvironment }
        return inside.contains(".git") && isWorktree(url) ? .worktree : nil
    }

    private static func kind(of name: String, beside names: Set<String>) -> Kind? {
        markers.first { $0.names.contains(name) && names.contains($0.beside) }?.kind
    }

    private static func kind(inside node: Int, _ tree: ScanTree, _ url: URL) -> Kind? {
        for child in tree.children(of: node) where !tree.flags(of: child).contains(.directory) {
            switch tree.name(of: child) {
            case "pyvenv.cfg": return .pythonEnvironment
            case ".git" where isWorktree(url): return .worktree
            default: continue
            }
        }
        return nil
    }

    /// A linked worktree's `.git` is a file naming the main repository's `worktrees/<name>`; a submodule's names `modules/`.
    private static func isWorktree(_ url: URL) -> Bool {
        guard let handle = try? FileHandle(forReadingFrom: url.appendingPathComponent(".git")),
              let data = try? handle.read(upToCount: 4096) else { return false }
        return String(decoding: data, as: UTF8.self).contains("/worktrees/")
    }
}

extension ProjectLeftover.Kind {
    public var title: String {
        switch self {
        case .nodeModules: "Installed npm packages"
        case .webBuild: "Web build output"
        case .cargoTarget: "Rust build output"
        case .swiftBuild: "Swift build output"
        case .pythonEnvironment: "Python environment"
        case .pods: "CocoaPods packages"
        case .worktree: "Git worktree"
        }
    }

    public var effect: String {
        switch self {
        case .nodeModules: "The project stops running until you install its packages again. Changes made by hand inside it are lost."
        case .webBuild: "The next build starts from nothing and takes longer once."
        case .cargoTarget: "The next cargo build compiles everything again."
        case .swiftBuild: "The next swift build compiles everything again."
        case .pythonEnvironment: "Scripts that use this environment stop working until you create it again and install its packages."
        case .pods: "The project stops building until pod install runs again."
        case .worktree: "Uncommitted work in it goes with it; macontrol does not check for any. Run git status there first, and git worktree prune in the main repository afterwards."
        }
    }
}
