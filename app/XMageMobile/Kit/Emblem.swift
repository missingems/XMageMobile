import SwiftUI

nonisolated struct Emblem: Hashable, Identifiable, Sendable {
    let id: Int
    let symbol: String
    let title: String
    let light: Color
    let dark: Color

    static let all: [Emblem] = {
        let pairs: [(Color, Color)] = [
            (Color(red: 0.96, green: 0.55, blue: 0.22), Color(red: 0.45, green: 0.10, blue: 0.12)),
            (Color(red: 0.36, green: 0.68, blue: 0.86), Color(red: 0.07, green: 0.19, blue: 0.40)),
            (Color(red: 0.56, green: 0.74, blue: 0.34), Color(red: 0.09, green: 0.27, blue: 0.18)),
            (Color(red: 0.66, green: 0.48, blue: 0.82), Color(red: 0.20, green: 0.09, blue: 0.32)),
            (Color(red: 0.95, green: 0.80, blue: 0.40), Color(red: 0.55, green: 0.32, blue: 0.09)),
            (Color(red: 0.34, green: 0.78, blue: 0.68), Color(red: 0.05, green: 0.27, blue: 0.29))
        ]
        let symbols: [(String, String)] = [
            ("flame.fill", "Flame"), ("moon.stars.fill", "Night"), ("leaf.fill", "Leaf"), ("eye.fill", "Seer"),
            ("sun.max.fill", "Sun"), ("snowflake", "Frost"), ("bird.fill", "Lark"), ("crown.fill", "Crown"),
            ("bolt.fill", "Storm"), ("drop.fill", "Tide"), ("pawprint.fill", "Hunter"), ("key.fill", "Key"),
            ("mountain.2.fill", "Peak"), ("fish.fill", "Fish"), ("tree.fill", "Oak"), ("hourglass", "Glass"),
            ("cat.fill", "Cat"), ("tortoise.fill", "Tortoise"), ("ladybug.fill", "Beetle"), ("shield.fill", "Ward"),
            ("hare.fill", "Hare"), ("wand.and.stars", "Wand"), ("lizard.fill", "Lizard"), ("book.fill", "Scholar")
        ]
        return symbols.enumerated().map { index, entry in
            let pair = pairs[(index + index / 6) % pairs.count]
            return Emblem(id: index, symbol: entry.0, title: entry.1, light: pair.0, dark: pair.1)
        }
    }()

    static func named(_ name: String) -> Emblem {
        var random = SeededRandom(name)
        return all[Int(random.next() % UInt64(all.count))]
    }

    static func chosen(_ index: Int, for name: String) -> Emblem {
        all.indices.contains(index) ? all[index] : named(name)
    }
}
