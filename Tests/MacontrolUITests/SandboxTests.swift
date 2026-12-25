import Foundation
@testable import MacontrolUI
import Testing

/// `Macontrol --demo`: removals look real and have no service behind them.
@MainActor struct SandboxTests {
    @Test func aRemovalOnlyPretends() async {
        let model = AppModel.sandbox()
        #expect(model.diskMap.trashService == nil && model.diskMap.scanEngine == nil)
        let before = model.diskMap.tree!.allocatedSize(of: 0)
        model.diskMap.beginReview()
        await model.diskMap.confirmReview()
        #expect(model.diskMap.tree!.allocatedSize(of: 0) < before)
        #expect(model.diskMap.trashed.count == 2)
    }

    @Test func otherSampleDataStillRefuses() async {
        let model = AppModel.demo(selection: .diskMap)
        model.diskMap.beginReview()
        await model.diskMap.confirmReview()
        #expect(model.diskMap.trashed.isEmpty)
    }
}
