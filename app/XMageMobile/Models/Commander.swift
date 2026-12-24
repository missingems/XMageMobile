import Foundation

nonisolated struct Commander: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    var set: String?
    var number: String?
    var casts: Int?
    var damage: [CommanderDamage]

    var tax: Int { (casts ?? 0) * 2 }

    enum CodingKeys: String, CodingKey {
        case id, name, set, number, casts, damage
    }

    init(id: String, name: String, set: String? = nil, number: String? = nil, casts: Int? = nil, damage: [CommanderDamage] = []) {
        self.id = id
        self.name = name
        self.set = set
        self.number = number
        self.casts = casts
        self.damage = damage
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? ""
        set = try c.decodeIfPresent(String.self, forKey: .set)
        number = try c.decodeIfPresent(String.self, forKey: .number)
        casts = try c.decodeIfPresent(Int.self, forKey: .casts)
        damage = try c.decodeIfPresent([CommanderDamage].self, forKey: .damage) ?? []
    }
}
