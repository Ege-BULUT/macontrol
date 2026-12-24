import Foundation

public enum SidebarItem: String, CaseIterable, Identifiable, Sendable {
    case overview
    case diskMap
    case clean
    case uninstall
    case debloat
    case history
    case agent

    public var id: String { rawValue }

    var title: String {
        switch self {
        case .overview: "Overview"
        case .diskMap: "Disk Map"
        case .clean: "Clean"
        case .uninstall: "Uninstall"
        case .debloat: "Debloat"
        case .history: "History"
        case .agent: "Agent"
        }
    }

    var systemImage: String {
        switch self {
        case .overview: "internaldrive"
        case .diskMap: "chart.pie"
        case .clean: "sparkles"
        case .uninstall: "trash.square"
        case .debloat: "scissors"
        case .history: "clock.arrow.circlepath"
        case .agent: "list.bullet.clipboard"
        }
    }

    #if os(Windows)
    /// Uninstall and Debloat work from macOS app bundles.
    public static let allCases: [SidebarItem] = [.overview, .diskMap, .clean, .history, .agent]
    #endif
}
