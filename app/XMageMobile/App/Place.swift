nonisolated enum Place: Hashable, Sendable {
    case allTables
    case yourTable
    case format(String)
    case ranking
    case decks
    case chat
    case settings

    var title: String {
        switch self {
        case .allTables: "All Tables"
        case .yourTable: "Your Table"
        case let .format(type): OnlineTable.formatName(type)
        case .ranking: "Ranking"
        case .decks: "Decks"
        case .chat: "Chat"
        case .settings: "Settings"
        }
    }

    var showsTables: Bool {
        switch self {
        case .allTables, .yourTable, .format: true
        default: false
        }
    }
}
