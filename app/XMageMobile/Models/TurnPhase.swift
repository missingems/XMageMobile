nonisolated enum TurnPhase: Int, CaseIterable, Comparable, Sendable {
    case upkeep, draw, main, combat, main2, end

    init?(step: String?) {
        switch step.flatMap(GameStep.init(rawValue:)) {
        case .UNTAP, .UPKEEP: self = .upkeep
        case .DRAW: self = .draw
        case .PRECOMBAT_MAIN: self = .main
        case .BEGIN_COMBAT, .DECLARE_ATTACKERS, .DECLARE_BLOCKERS, .FIRST_COMBAT_DAMAGE, .COMBAT_DAMAGE, .END_COMBAT: self = .combat
        case .POSTCOMBAT_MAIN: self = .main2
        case .END_TURN, .CLEANUP: self = .end
        case nil: return nil
        }
    }

    static func < (a: TurnPhase, b: TurnPhase) -> Bool { a.rawValue < b.rawValue }

    var title: String {
        switch self {
        case .upkeep: "Upkeep"
        case .draw: "Draw"
        case .main: "Main I"
        case .combat: "Combat"
        case .main2: "Main II"
        case .end: "End"
        }
    }

    var stop: TurnStops.Step? {
        switch self {
        case .upkeep: .upkeep
        case .draw: .draw
        case .main: .main1
        case .combat: nil
        case .main2: .main2
        case .end: .endOfTurn
        }
    }
}
