import SwiftUI

struct HubSeat: View {
    let player: Player
    let state: GameState
    let isWing: Bool
    let unit: CGFloat
    let action: () -> Void

    private var stats: [PlayerStat] {
        PlayerStats.stats(for: player, in: state, showsHand: !player.isYou)
    }

    private var chips: [PlayerStat] {
        let urgent = stats.filter { $0.id.hasPrefix("cmd-") }.max { (Int($0.text.prefix { $0 != "/" }) ?? 0) < (Int($1.text.prefix { $0 != "/" }) ?? 0) }
        return stats.filter { $0.id == "hand" } + (urgent.map { [$0] } ?? [])
    }

    private var name: String {
        player.isYou ? "You" : player.name.replacing(/^Computer (?=\d)/, with: "CPU ")
    }

    private var summary: String {
        var parts = ["\(player.isYou ? "You" : player.name), \(player.life) life"]
        parts += stats.map(\.label)
        if player.isActive { parts.append("current turn") }
        return parts.joined(separator: ", ")
    }

    private var hint: String {
        if player.choosable { return "Choose this player" }
        return player.isYou ? "" : "Looks at this side of the table"
    }

    var body: some View {
        Button(action: action) {
            content
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(4 * unit)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background { plate }
                .opacity(player.hasLeft ? 0.35 : 1)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(summary)
        .accessibilityHint(hint)
        .accessibilityAddTraits(.isButton)
    }

    private var content: some View {
        let layout = isWing ? AnyLayout(VStackLayout(spacing: 1 * unit)) : AnyLayout(HStackLayout(spacing: 5 * unit))
        return layout {
            Text(name)
                .font(.body(10.5 * unit))
                .foregroundStyle(Theme.paper)
            life
            if !player.isYou {
                ForEach(isWing ? chips : Array(chips.prefix(1))) { chip($0) }
            }
        }
    }

    private var life: some View {
        Text(player.life, format: .number)
            .font(.display((isWing ? 23 : 19) * unit))
            .monospacedDigit()
            .foregroundStyle(player.life <= 5 ? Theme.rose : Theme.gold)
            .contentTransition(.numericText(value: Double(player.life)))
            .animation(.snappy, value: player.life)
    }

    private var plate: some View {
        RoundedRectangle(cornerRadius: 13 * unit)
            .fill(player.isActive ? Theme.slate : .clear)
            .strokeBorder(player.choosable ? Theme.azure : .clear, lineWidth: 3)
            .padding(3 * unit)
    }

    private func chip(_ stat: PlayerStat) -> some View {
        HStack(spacing: 2 * unit) {
            Image(systemName: stat.symbol).font(.system(size: 7.5 * unit, weight: .bold))
            Text(stat.text).font(.body(9.5 * unit)).monospacedDigit()
        }
        .foregroundStyle(stat.fill == Theme.rose ? Theme.rose : Theme.paper.opacity(0.8))
    }
}
