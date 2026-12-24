import AgentKit
import Foundation
import MacontrolCore

/// Wording shared by the app and the terminal UI.
enum AgentText {
    static func state(_ session: AgentSession) -> String {
        switch session.state {
        case .draft: session.items.isEmpty ? "Points at one place" : "Still being prepared"
        case .waiting: "Waiting for you"
        case .applying: "Moving to the \(Here.trash)"
        case .done: "Done"
        case .declined: "Declined, nothing moved"
        }
    }

    static func summary(_ session: AgentSession) -> String {
        if session.isDecided {
            let moved = session.items.count { $0.status == .inTrash }
            return moved == 0 ? "Nothing was moved" : "\(moved == 1 ? "1 item" : "\(moved) items") in the \(Here.trash), \(session.inTrashBytes.formattedBytes)"
        }
        let count = session.chosen.count
        return count == 0 ? "Nothing ticked" : "\(count == 1 ? "1 item" : "\(count) items") ticked, \(session.chosenBytes.formattedBytes)"
    }

    static func footnote(_ session: AgentSession) -> String {
        session.isDecided
            ? (session.inTrashBytes > 0 ? "Empty the \(Here.trash) to free the space, or put items back from History." : "\(session.agent) knows your answer.")
            : "\(session.agent) sees your ticks and your answer."
    }
}
