import Foundation

nonisolated enum StoreEvent: Sendable {
    case gameStarted
    case prompt(Prompt)
    case talk(ChatMessage)
}
