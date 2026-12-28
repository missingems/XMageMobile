extension TurnStops.Step {
    var title: String {
        switch self {
        case .upkeep: "Upkeep"
        case .draw: "Draw"
        case .main1: "First Main"
        case .beforeCombat: "Before Combat"
        case .endOfCombat: "End of Combat"
        case .main2: "Second Main"
        case .endOfTurn: "End of Turn"
        }
    }
}
