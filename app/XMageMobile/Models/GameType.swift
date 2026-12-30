import Foundation

nonisolated struct GameType: Codable, Identifiable, Hashable, Sendable {
    static let duel = GameType(name: "Two Player Duel", minPlayers: 2, maxPlayers: 2, commander: false)
    static let commander = GameType(name: "Commander Free For All", minPlayers: 3, maxPlayers: 4, commander: true)
    static let commanderDuel = GameType(name: "Commander Two Player Duel", minPlayers: 2, maxPlayers: 2, commander: true)

    let name: String
    var minPlayers: Int
    var maxPlayers: Int
    var commander: Bool

    var id: String { name }
}
