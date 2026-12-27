import Foundation

nonisolated enum TableFilter: String, CaseIterable, Sendable {
    case all = "All"
    case commander = "Commander"
    case duel = "1v1"
    case open = "Open"

    func includes(_ table: OnlineTable) -> Bool {
        switch self {
        case .all: true
        case .commander: table.isCommander
        case .duel: table.seats.count == 2
        case .open: table.freeSeats > 0 && !table.passworded
        }
    }
}
