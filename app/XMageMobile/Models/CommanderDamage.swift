import Foundation

nonisolated struct CommanderDamage: Codable, Hashable, Sendable {
    let playerId: String
    let amount: Int
}
