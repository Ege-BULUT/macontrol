import Foundation

/// Uninstall and Debloat are not on Windows, so nothing here is ever on screen.
extension TerminalUI {
    var appKeys: [(String, String, TerminalKey)] { [] }
    var appDialog: TerminalDialog? { nil }
    func loadApps(again: Bool) async {}
    func loadPlanIfNeeded() {}
    func selectApp(_ url: URL?) {}
    func editAppFilter(_ change: (inout String) -> Void) {}
    func pressInApps(_ key: TerminalKey) {}
    func drawApps(_ area: Area, _ canvas: inout TerminalCanvas) {}
}
