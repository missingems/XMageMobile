import Foundation

nonisolated struct CardFacts: Codable, Hashable, Sendable {
    var name: String
    var typeLine: String
    var manaValue: Double
    var manaCost: String
    var colors: [String]
    var colorIdentity: [String]
    var set: String
    var number: String
    var rarity: String
    var legalities: [String: String]?
    var checked: Date?

    var isFresh: Bool {
        guard legalities != nil, let checked else { return false }
        return checked.timeIntervalSinceNow > -7 * 24 * 60 * 60
    }

    var isLand: Bool { typeLine.components(separatedBy: " // ")[0].contains("Land") }
    var canLead: Bool { typeLine.contains("Legendary") && (typeLine.contains("Creature") || typeLine.contains("Planeswalker")) }
}
