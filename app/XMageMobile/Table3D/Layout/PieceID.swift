nonisolated enum PieceID: Hashable, Sendable {
    case card(String)
    case library(String)
    case graveyard(String)
    case exile(String)
    case command(String)

    var cardId: String? {
        if case let .card(id) = self { return id }
        return nil
    }
}
