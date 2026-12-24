import Foundation

nonisolated enum DeckRole: Hashable, Sendable {
    case mine
    case opponent(Int)

    var title: String {
        switch self {
        case .mine: "Pick Your Deck"
        case let .opponent(index): "Rival \(index + 1)’s Deck"
        }
    }
}
