import AppKit
import SwiftUI
import Testing
@testable import MacontrolUI

/// The rows of the sidebar, in the window itself. The keys (⌘1 and on) set the selection without them, and the
/// pictures only show it, so neither noticed that a click on a row did nothing in 0.2.0 and 0.3.0.
@Suite struct SidebarTests {
    @Test func everyRowOpensItsSection() throws {
        let model = AppModel.demo(selection: .overview)
        let hosting = NSHostingView(rootView: RootView(model: model))
        let window = SnapshotRenderer.offscreenWindow(size: SnapshotRenderer.windowSize, styleMask: [.titled, .fullSizeContentView])
        window.contentView = hosting
        defer { window.orderOut(nil) }
        RunLoop.main.run(until: Date().addingTimeInterval(0.5))

        let sidebar = try #require(tables(in: hosting).first { $0.numberOfRows == SidebarItem.allCases.count })
        // The first row last: it is selected already.
        for (row, item) in SidebarItem.allCases.enumerated().reversed() {
            sidebar.selectRowIndexes([row], byExtendingSelection: false)
            RunLoop.main.run(until: Date().addingTimeInterval(0.05))
            #expect(model.selection == item)
        }
    }

    private func tables(in view: NSView) -> [NSTableView] {
        (view as? NSTableView).map { [$0] } ?? view.subviews.flatMap(tables)
    }
}
