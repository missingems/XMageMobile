import Foundation

nonisolated enum DeckChoice: Hashable, Sendable {
    case random
    case library(String)
    case text(name: String, list: String)

    var fields: [String: Any] {
        switch self {
        case .random: [:]
        case let .library(path): ["deck": path]
        case let .text(name, list): ["deckName": name, "deckText": list]
        }
    }
}
