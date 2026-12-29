import SwiftUI

struct PlayerBadge: View {
    let player: Player
    let state: GameState
    let isMine: Bool
    let clock: GameClock?
    let unit: CGFloat
    let isFocused: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Group {
                if isMine {
                    mine
                } else {
                    theirs
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(description)
        .accessibilityHint(player.choosable ? "Choose this player" : isMine ? "" : "Looks at this side of the table")
        .accessibilityAddTraits(.isButton)
    }

    private var colors: [String] { ManaIdentity.colors(of: player, in: state) }
    private var shortName: String { player.name.replacing(/^Computer (?=\d)/, with: "CPU ") }
    private var stats: [PlayerStat] { PlayerStats.stats(for: player, in: state, showsHand: !isMine) }

    private var description: String {
        (["\(isMine ? "You" : player.name), \(player.life) life"] + stats.map(\.label) + (player.isActive ? ["their turn"] : [])).joined(separator: ", ")
    }

    private var face: some View {
        PortraitFace(player: player, colors: colors, size: (isMine ? 58 : 36) * unit, isSelectable: player.choosable, isActive: player.isActive)
    }

    private var mine: some View {
        HStack(alignment: .bottom, spacing: -14 * unit) {
            face
            LifeGem(life: player.life, size: 21 * unit)
        }
        .overlay(alignment: .topLeading) {
            VStack(alignment: .leading, spacing: 2) {
                time
                ForEach(rows(stats, per: 2), id: \.first!.id) { row in
                    HStack(spacing: 2) {
                        ForEach(row) { chip($0) }
                    }
                }
            }
            .fixedSize()
            .alignmentGuide(.top) { $0[.bottom] + 2 }
        }
    }

    private var theirs: some View {
        VStack(spacing: 2) {
            HStack(spacing: 5 * unit) {
                face
                Text(shortName)
                    .font(.display(13 * unit))
                    .foregroundStyle(Theme.paper)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(maxWidth: .infinity)
                LifeGem(life: player.life, size: 17 * unit)
            }
            .padding(3 * unit)
            .background { HUDPlate(fill: player.isActive ? Theme.slate : Theme.panelDark, radius: 21 * unit, edge: isFocused ? Theme.gold : Theme.lineDark) }
            HStack(spacing: 2) {
                time
                ForEach(stats) { chip($0) }
            }
            .fixedSize()
        }
    }

    @ViewBuilder private var time: some View {
        if let clock {
            PortalClockText(clock: clock, size: 14 * unit).padding(.horizontal, 3)
        }
    }

    private func chip(_ stat: PlayerStat) -> some View {
        StatChip(symbol: stat.symbol, text: stat.text, fill: stat.fill, size: 10 * unit)
    }

    private func rows(_ items: [PlayerStat], per count: Int) -> [[PlayerStat]] {
        stride(from: 0, to: items.count, by: count).map { Array(items[$0..<min($0 + count, items.count)]) }
    }
}
