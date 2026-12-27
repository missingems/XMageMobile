nonisolated enum TouchTarget: Equatable, Sendable {
    case hand(String)
    case piece(PieceID)
    case toy(String)
    case bay(String)
    case felt
}
