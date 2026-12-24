import Foundation

public enum SidebarItem: String, CaseIterable, Identifiable, Sendable {
    case overview
    case diskMap
    case clean
    case uninstall
    case debloat
    case history
    case agent
    // After the first seven, so the keys people know stay theirs.
    case duplicates
    case startup
    case memory

    public var id: String { rawValue }

    var title: String {
        switch self {
        case .overview: "Overview"
        case .diskMap: "Disk Map"
        case .clean: "Clean"
        case .duplicates: "Duplicates"
        case .uninstall: "Uninstall"
        case .debloat: "Debloat"
        case .startup: "Startup"
        case .memory: "Memory"
        case .history: "History"
        case .agent: "Agent"
        }
    }

    var systemImage: String {
        switch self {
        case .overview: "internaldrive"
        case .diskMap: "chart.pie"
        case .clean: "sparkles"
        case .duplicates: "doc.on.doc"
        case .uninstall: "trash.square"
        case .debloat: "scissors"
        case .startup: "power"
        case .memory: "memorychip"
        case .history: "clock.arrow.circlepath"
        case .agent: "list.bullet.clipboard"
        }
    }

    #if os(Windows)
    /// Uninstall and Debloat work from macOS app bundles.
    public static let allCases: [SidebarItem] = [.overview, .diskMap, .clean, .history, .agent, .duplicates, .startup, .memory]
    #endif

    /// Its key, with ⌘ in the window and alone in the terminal: 1 to 9, then 0.
    var digit: Character { Character(String((Self.allCases.firstIndex(of: self)! + 1) % 10)) }
}
