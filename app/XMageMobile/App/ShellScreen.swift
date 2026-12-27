import Foundation

nonisolated enum ShellScreen: Hashable, Sendable {
    case home
    case online
    case computer
    case decks(DeckRole?)
    case deck(String)
    case settings(SettingsTab)
}
