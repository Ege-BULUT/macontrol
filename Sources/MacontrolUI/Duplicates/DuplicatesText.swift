import Foundation
import MacontrolCore
import ScanEngine

/// What the Duplicates screen says, in the window and in the terminal.
extension DuplicatesModel {
    var headline: String {
        if isScanning { return "Looking for copies in \(scope.title)…" }
        if groups.isEmpty { return hasScanned ? "No copies in \(scope.title)" : "Find files you have twice" }
        return "Up to \(extraBytes.formattedBytes) in copies"
    }

    var subheadline: String {
        if let scanError { return "The scan stopped: \(scanError)" }
        if isScanning {
            return switch progress {
            case .comparing(let done, let total): "Comparing files, \(done.formattedBytes) of \(total.formattedBytes)"
            case .listing(let files): "\(files.formatted()) files so far"
            case nil: "Listing files"
            }
        }
        let found = groups.isEmpty ? Self.scopeNote
            : "\(groups.count == 1 ? "1 file has" : "\(groups.count.formatted()) files have") exact copies in \(scope.title). One of each always stays."
        return unread == 0 ? found : "\(unreadNote) \(found)"
    }

    /// Files of a size that others have too. Whether they have copies, nobody knows.
    var unreadNote: String { "\(unread == 1 ? "1 file" : "\(unread.formatted()) files") could not be read." }

    static let scopeNote = "Compares every byte of files of \(ScanEngine.smallestDuplicate.formattedBytes) and more. Leaves out apps and their parts, caches, "
        + "hidden folders, folders with a Git repository and \(library), where a missing file breaks something."

    #if os(Windows)
    private static let library = "AppData"
    #else
    private static let library = "your Library"
    #endif

    var selectionSummary: String { selection.isEmpty ? "Nothing selected" : "\(selection.count) selected, \(estimate.words(isPermanent: hardcore.isOn))" }

    var footnote: String { Self.footnote(estimate, isHardcore: hardcore.isOn, hasSelection: !selection.isEmpty) }

    static func footnote(_ estimate: SpaceEstimate, isHardcore: Bool, hasSelection: Bool) -> String {
        if case .freesNow(let estimate) = estimate, estimate.sharedElsewhere > 0, hasSelection {
            return "\(estimate.sharedElsewhere.formattedBytes) more is shared with the copy that stays, so it frees nothing." + (isHardcore ? " " + permanent : "")
        }
        if isHardcore { return permanent }
        return "Files go to the \(Here.trash). Each is compared with the copy that stays once more before it moves."
    }

    private static let permanent = "Hardcore mode is on: files skip the \(Here.trash) and can't be put back."

    static func title(_ group: DuplicateGroup) -> String { "\(group.files.count) copies, \(group.size.formattedBytes) each" }
}
