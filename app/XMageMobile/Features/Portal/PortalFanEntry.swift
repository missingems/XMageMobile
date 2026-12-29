import Foundation

nonisolated struct PortalFanEntry: Identifiable, Equatable, Sendable {
    let id: Int
    let title: String
    let phase: TurnPhase
    let mine: Bool
    let number: Int?
    let isPast: Bool
    let isNow: Bool

    static func entries(myTurn: Bool, now: TurnPhase?) -> [PortalFanEntry] {
        var entries = TurnPhase.allCases.map { phase in
            PortalFanEntry(id: phase.rawValue, title: phase.title, phase: phase, mine: myTurn, number: phase.rawValue + 1,
                           isPast: now.map { phase < $0 } ?? false, isNow: phase == now)
        }
        entries.append(PortalFanEntry(id: entries.count, title: myTurn ? "Their Turn" : "My Turn", phase: myTurn ? .upkeep : .main,
                                      mine: !myTurn, number: nil, isPast: false, isNow: false))
        return entries
    }
}
