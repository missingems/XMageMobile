nonisolated enum TableActivity: Equatable {
    case moving
    case gentle
    case still

    var framesPerSecond: Double? {
        switch self {
        case .moving: nil
        case .gentle: 30
        case .still: 2
        }
    }
}
