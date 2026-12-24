import Cleaner
import Foundation
import MacontrolCore

/// What the Clean screen says, in the window and in the terminal.
extension CleanModel {
    var headline: String {
        if isScanning { return "Scanning… \(cleanableBytes.formattedBytes) so far" }
        if items.isEmpty { return hasScanned ? "Nothing to clean" : "Find junk you can remove" }
        return "\(cleanableBytes.formattedBytes) can be cleaned"
    }

    var subheadline: String {
        if let error = scanError { return "The scan stopped: \(error)" }
        if items.isEmpty && !isScanning {
            return "Caches, logs and build data that apps rebuild on their own."
        }
        let count = items.count
        return "\(count == 1 ? "1 item" : "\(count) items"). Safe items are selected; the rest wait for you."
    }

    var selectionSummary: String {
        let count = selectedItems.count
        guard count > 0 else { return "Nothing selected" }
        let selected = "\(count) selected"
        if hardcore.isOn {
            switch estimate {
            case .working: return "\(selected), working out what this frees…"
            case .freesNow(let estimate): return "\(selected), frees up to \(estimate.freesNow.formattedBytes)"
            case .atMost(let bytes): return "\(selected), frees up to \(bytes.formattedBytes)"
            }
        }
        switch estimate {
        case .working: return "\(selected), working out what this frees…"
        case .freesNow(let estimate): return "\(selected), frees about \(estimate.freesNow.formattedBytes) once you empty the \(Here.trash)"
        case .atMost(let bytes): return "\(selected), frees at most \(bytes.formattedBytes) once you empty the \(Here.trash)"
        }
    }

    var footnote: String {
        if case .freesNow(let estimate) = estimate, estimate.sharedElsewhere > 0 {
            return "\(estimate.sharedElsewhere.formattedBytes) more is shared with other files and stays in use."
        }
        if !inTrash.isEmpty {
            return "\(inTrashBytes.formattedBytes) is in the \(Here.trash) and frees when you empty it."
        }
        if hardcore.isOn { return "Hardcore mode is on: items skip the \(Here.trash) and can't be put back." }
        return "Items go to the \(Here.trash). Put them back from History until you empty the \(Here.trash)."
    }

    var reviewMessage: String {
        let frees: String = switch estimate {
        case .freesNow(let estimate): "Frees about \(estimate.freesNow.formattedBytes) once you empty the \(Here.trash)."
        case .atMost(let bytes): "Frees at most \(bytes.formattedBytes) once you empty the \(Here.trash)."
        case .working: "Space is freed once you empty the \(Here.trash)."
        }
        return "\(frees) Put them back from History until you empty the \(Here.trash)."
    }
}

extension CleanReview {
    var warning: String? {
        var parts: [String] = []
        if hiddenBySearch > 0 {
            parts.append("\(hiddenBySearch) of these \(hiddenBySearch == 1 ? "is" : "are") hidden by your search.")
        }
        if nestedCount > 0 {
            parts.append("\(nestedCount) selected \(nestedCount == 1 ? "item is" : "items are") inside a folder listed here and move with it.")
        }
        return parts.isEmpty ? nil : parts.joined(separator: " ")
    }
}
