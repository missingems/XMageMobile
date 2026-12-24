import Foundation

nonisolated struct DeckSummary: Identifiable, Hashable, Sendable {
    static let importedPrefix = "imported:"
    static let mine = "My Decks"
    static let imported = "Imported"

    let id: String
    var name: String
    var folder: String

    var isImported: Bool { id.hasPrefix(Self.importedPrefix) }
}
