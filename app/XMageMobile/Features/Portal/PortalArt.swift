import Foundation

nonisolated struct PortalArt: Hashable, Sendable {
    var set: String?
    var number: String?
    var name: String
    var faceDown = false
    var card: Card

    init(_ card: Card) {
        set = card.set
        number = card.number
        name = card.name
        faceDown = card.faceDown
        var plain = Card(id: "", name: card.name)
        plain.manaCost = card.manaCost
        plain.typeLine = card.typeLine
        plain.types = card.types
        plain.colors = card.colors
        plain.rules = card.rules
        plain.power = card.power
        plain.toughness = card.toughness
        self.card = plain
    }

    var key: String { faceDown ? "back" : "\(set ?? "")/\(number ?? "")/\(name)" }
}
