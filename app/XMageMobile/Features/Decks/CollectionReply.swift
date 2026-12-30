import Foundation

nonisolated struct CollectionReply: Decodable, Sendable {
    struct Entry: Decodable, Sendable {
        struct Face: Decodable, Sendable {
            let manaCost: String?
            let colors: [String]?

            enum CodingKeys: String, CodingKey {
                case manaCost = "mana_cost"
                case colors
            }
        }

        let name: String
        let typeLine: String?
        let cmc: Double?
        let manaCost: String?
        let colors: [String]?
        let colorIdentity: [String]?
        let set: String
        let number: String
        let rarity: String?
        let faces: [Face]?
        let legalities: [String: String]?

        enum CodingKeys: String, CodingKey {
            case name, cmc, colors, set, rarity, legalities
            case typeLine = "type_line"
            case manaCost = "mana_cost"
            case colorIdentity = "color_identity"
            case number = "collector_number"
            case faces = "card_faces"
        }

        var facts: CardFacts {
            CardFacts(name: name, typeLine: typeLine ?? "", manaValue: cmc ?? 0,
                      manaCost: manaCost ?? faces?.first?.manaCost ?? "",
                      colors: colors ?? faces?.first?.colors ?? [],
                      colorIdentity: colorIdentity ?? [],
                      set: set.uppercased(), number: number, rarity: rarity ?? "", legalities: legalities, checked: .now)
        }
    }

    let data: [Entry]
}
