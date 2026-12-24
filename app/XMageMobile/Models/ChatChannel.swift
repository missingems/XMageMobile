import Foundation

nonisolated enum ChatChannel: String, Codable, CaseIterable, Sendable {
    case lobby, table, game
}
