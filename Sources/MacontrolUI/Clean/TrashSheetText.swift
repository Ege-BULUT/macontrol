import Foundation
import MacontrolCore

/// One item a confirmation sheet will move, exactly as it is sent to `TrashService`.
struct TrashSheetRow: Identifiable, Hashable {
    let url: URL
    let bytes: UInt64
    var id: URL { url }
}

/// Permanent-mode copy shared by every confirmation sheet, word for word from DESIGN-debloat sections 1.4 and 2.6.
enum PermanentText {
    static let strip = "Permanent: skips the Trash"
    static let listHeader = "Deletes permanently"
    static let trashOnlyHeader = "Moved to the Trash"
    static let confirm = "Delete Permanently"
    static let restorePointLabel = "Create a restore point first (Time Machine local snapshot, about a minute)"
    static let restorePointNote = "Rolling back returns every file on this Mac to this moment; anything newer is lost. While it "
        + "exists, the deleted items still use their space. macOS may remove it on its own. It is not a backup."
    static let restorePointTooFull = "Not enough free space for a restore point."
    static let restorePointOtherDisk = "A restore point covers only the startup disk, and some of these items are on another disk."
    static let restorePointSpace = "Space comes back when the restore point is removed."
    static let creatingRestorePoint = "Creating a restore point…"
    static let snapshotNote = "The rest is held by local snapshots or shared with other files, and comes back when macOS "
        + "removes those snapshots."

    static func restorePointFailed(_ reason: String) -> String {
        "Couldn't create a restore point: \(reason). Delete anyway?"
    }

    /// The sheet message: "They skip the Trash and can't be put back. Frees up to X."
    static func message(freesUpTo bytes: UInt64) -> String {
        "They skip the Trash and can't be put back. Frees up to \(bytes.formattedBytes)."
    }

    /// "Delete N items permanently?"
    static func title(count: Int) -> String {
        count == 1 ? "Delete 1 item permanently?" : "Delete \(count) items permanently?"
    }

    /// A partly deleted item: the rest is in the Trash under its own name (DESIGN-debloat sections 1.4 and 2.4).
    static func partlyDeleted(_ name: String) -> String {
        "Partly deleted. The rest is in the Trash as \"\(name)\"; empty the Trash to finish."
    }

    /// "Deleted N items permanently" / "Deleted M of N items" (DESIGN-debloat section 1.4). Items that went to the
    /// Trash on purpose (D4) are not counted as deleted; their rows say where they went.
    static func summary(deleted: Int, of count: Int) -> String {
        if deleted == count { return count == 1 ? "Deleted permanently" : "Deleted \(count) items permanently" }
        if deleted == 0 { return count == 1 ? "Nothing was deleted" : "None of the \(count) items were deleted" }
        return "Deleted \(deleted) of \(count) items"
    }

    /// "Freed X. These can't be put back.", X measured from `VolumeSummary.available` before and after the batch, and
    /// the snapshot line when X is below half of `estimate`, what the deleted items were expected to free.
    static func result(deletedAny: Bool, freed: UInt64?, estimate: UInt64) -> String {
        guard deletedAny else { return "Nothing was deleted." }
        guard let freed else { return "These can't be put back." }
        let line = "Freed \(freed.formattedBytes). These can't be put back."
        return freed < estimate / 2 ? line + " " + snapshotNote : line
    }
}

extension Array where Element == URL {
    /// Drops every URL that lies inside another URL of the array: moving the folder moves them too,
    /// and a confirmation must name what is really removed (F-0050).
    func removingNested() -> [URL] {
        let paths = Set(map { $0.standardizedFileURL.path })
        return filter { url in !url.standardizedFileURL.enclosingFolders.contains { paths.contains($0.path) } }
    }
}
