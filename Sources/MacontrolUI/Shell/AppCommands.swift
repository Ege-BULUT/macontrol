import SwiftUI

/// Menu bar commands: ⌘1-⌘7 switch sections, ⌘R rescans, ⌘O scans a chosen folder.
public struct AppCommands: Commands {
    let model: AppModel

    public init(model: AppModel) {
        self.model = model
    }

    public var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("Scan Folder…") { model.isChoosingFolder = true }
                .keyboardShortcut("o")
        }
        CommandGroup(before: .sidebar) {
            ForEach(SidebarItem.allCases) { item in
                Button(item.title) { model.selection = item }
                    .keyboardShortcut(item.shortcut)
            }
            Divider()
            Button("Rescan") { model.rescan() }
                .keyboardShortcut("r")
            // Off only: nothing in a menu or on the keyboard turns hardcore mode on (DESIGN-debloat section 1.2).
            if model.hardcore.isOn {
                Button(HardcoreText.menuTurnOff) { model.hardcore.isOn = false }
            }
            Divider()
        }
    }
}

extension SidebarItem {
    /// ⌘1-⌘7, in sidebar order.
    var shortcut: KeyEquivalent {
        KeyEquivalent(Character(String(Self.allCases.firstIndex(of: self)! + 1)))
    }
}
