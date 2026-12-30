nonisolated struct LayoutInput: Equatable, Sendable {
    var state: GameState
    var viewport: TableViewport
    var promptMode: Prompt.Mode?
    var targetIds: Set<String> = []
    var focusedPlayerId: String?
    var isHandTucked = false
    var isPaying = false
    var openLands: String?
    var raisedCardId: String?
    var draggedCardId: String?
    var dragPoint: SIMD2<Float>?
}
