import SwiftUI

nonisolated struct PortalStat: Equatable, Sendable {
    enum Tone: Equatable, Sendable {
        case plain, grown, hurt

        var color: Color {
            switch self {
            case .plain: .white
            case .grown: Color(red: 0.49, green: 1, blue: 0.60)
            case .hurt: Color(red: 1, green: 0.55, blue: 0.5)
            }
        }
    }

    let text: String
    var power = Tone.plain
    var toughness = Tone.plain

    static func of(_ card: Card) -> PortalStat? {
        guard let text = PortalLayout.stat(card) else { return nil }
        guard !card.faceDown, card.showsPowerToughness else { return PortalStat(text: text) }
        let change = card.counters.reduce(0) { total, counter in
            switch counter.name.lowercased() {
            case "p1p1", "+1/+1": total + counter.count
            case "m1m1", "-1/-1": total - counter.count
            default: total
            }
        }
        let tone: Tone = change > 0 ? .grown : change < 0 ? .hurt : .plain
        return PortalStat(text: text, power: tone, toughness: (card.damage ?? 0) > 0 ? .hurt : tone)
    }

    var label: Text {
        let parts = text.split(separator: "/", maxSplits: 1).map(String.init)
        guard parts.count == 2 else { return Text(text) }
        let first = Text(parts[0]).foregroundStyle(power.color)
        let last = Text(parts[1]).foregroundStyle(toughness.color)
        return Text("\(first)/\(last)")
    }
}
