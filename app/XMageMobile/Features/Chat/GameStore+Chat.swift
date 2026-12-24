extension GameStore {
    func lines(in channel: ChatChannel) -> [ChatMessage] {
        switch channel {
        case .lobby: lobbyChat
        case .table: tableChat
        case .game: gameChat
        }
    }
}
