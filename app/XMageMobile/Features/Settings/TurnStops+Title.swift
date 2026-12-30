extension TurnStops.Step {
    var title: String {
        switch self {
        case .upkeep: "Upkeep"
        case .draw: "Draw"
        case .main1: "Main I"
        case .beforeCombat: "Before Combat"
        case .endOfCombat: "End of Combat"
        case .main2: "Main II"
        case .endOfTurn: "End of Turn"
        }
    }
}
