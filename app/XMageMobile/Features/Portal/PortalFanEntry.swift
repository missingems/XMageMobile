import Foundation

nonisolated struct PortalFanEntry: Identifiable, Equatable, Sendable {
    let id: Int
    let title: String
    let phase: TurnPhase
    let mine: Bool
    let isPast: Bool
    let isNow: Bool
    var passesTurn = false

    var isBlue: Bool { mine || passesTurn }

    static func entries(myTurn: Bool, now: TurnPhase?) -> [PortalFanEntry] {
        var entries = TurnPhase.allCases.map { phase in
            PortalFanEntry(id: phase.rawValue, title: phase.title, phase: phase, mine: myTurn,
                           isPast: now.map { phase < $0 } ?? false, isNow: phase == now)
        }
        entries.append(PortalFanEntry(id: entries.count, title: myTurn ? "Pass Turn" : "My Turn", phase: myTurn ? .upkeep : .main,
                                      mine: !myTurn, isPast: false, isNow: false, passesTurn: myTurn))
        return entries
    }
}
