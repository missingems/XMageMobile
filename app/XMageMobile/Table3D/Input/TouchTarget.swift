nonisolated enum TouchTarget: Equatable, Sendable {
    case hand(String)
    case piece(PieceID)
    case bay(String)
    case felt
}
