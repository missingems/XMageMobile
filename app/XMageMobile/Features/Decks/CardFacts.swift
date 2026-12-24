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

    var isLand: Bool { typeLine.components(separatedBy: " // ")[0].contains("Land") }
    var canLead: Bool { typeLine.contains("Legendary") && (typeLine.contains("Creature") || typeLine.contains("Planeswalker")) }
}
