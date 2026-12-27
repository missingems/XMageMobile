nonisolated extension GameState {
    func marking(_ prompt: Prompt?) -> GameState {
        guard prompt?.kind == .target, let offered = prompt?.targetIds, !offered.isEmpty else { return self }
        var copy = self
        for index in copy.players.indices where offered.contains(copy.players[index].id) {
            copy.players[index].choosable = true
        }
        return copy
    }
}
