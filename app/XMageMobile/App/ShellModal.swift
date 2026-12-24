import Foundation

nonisolated enum ShellModal: Hashable, Sendable {
    case welcome
    case connection
    case createTable
    case password(OnlineTable)
    case importDeck
    case chooseCommander(String)
    case renameDeck(String)
    case deleteDeck(String)
    case notificationPrimer
}
