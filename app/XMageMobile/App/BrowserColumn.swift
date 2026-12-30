nonisolated enum BrowserColumn: Hashable, Sendable {
    case tables
    case chooseDeck
    case players
    case chat(ChatChannel)
    case ranking
    case folders
    case folder(String)
    case deck(String)
    case settings
    case setting(SettingsTab)
}
