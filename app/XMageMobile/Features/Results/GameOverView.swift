import SwiftUI

struct GameOverView: View {
    let result: GameResult
    let onRematch: (() -> Void)?
    let onLeave: () -> Void

    @Environment(GameStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isRevealed = false

    private var standings: [String] {
        guard let players = store.game?.players, players.count > 2 else { return [] }
        let gone = store.matchStats.eliminated
        var alive = players.filter { !gone.contains($0.name) }
        alive.sort { $0.isYou == result.won && $1.isYou != result.won }
        return alive.map(\.name) + gone.reversed()
    }

    var body: some View {
        ZStack {
            RoomBackdrop(dim: result.won ? 0.1 : 0.5)
            if result.won {
                RadialGradient(colors: [Theme.brassLight.opacity(0.4), .clear], center: .top, startRadius: 0, endRadius: 460)
                    .ignoresSafeArea()
            }
            FallingBits(isVictory: result.won)
            VStack(spacing: 10) {
                Text(result.won ? "Victory" : "Defeat")
                    .font(.display(64))
                    .foregroundStyle(LinearGradient(
                        colors: result.won ? [.white, Theme.brassLight, Theme.brass] : [Theme.parchment, Theme.slateLight],
                        startPoint: .top, endPoint: .bottom))
                    .shadow(color: .black, radius: 0, y: 4)
                    .shadow(color: (result.won ? Theme.ember : Theme.azure).opacity(0.7), radius: 24)
                    .scaleEffect(isRevealed || reduceMotion ? 1 : 2.2)
                    .opacity(isRevealed ? 1 : 0)
                    .accessibilityAddTraits(.isHeader)
                if !result.summary.isEmpty {
                    RuleText(result.summary, size: 16)
                        .fontWeight(.bold)
                        .foregroundStyle(Theme.parchment)
                        .multilineTextAlignment(.center)
                        .lineLimit(3)
                }
                stats
                    .opacity(isRevealed ? 1 : 0)
                    .offset(y: isRevealed || reduceMotion ? 0 : 30)
                HStack(spacing: 16) {
                    Button(onRematch == nil ? "Back to the Lobby" : "Home", action: onLeave)
                        .buttonStyle(.game(onRematch == nil ? .primary : .secondary, size: 20))
                    if let onRematch {
                        Button("Rematch", action: onRematch)
                            .buttonStyle(.game(.primary, size: 22))
                    }
                }
                .padding(.top, 4)
            }
            .padding(16)
        }
        .presentationBackground(Theme.ink)
        .interactiveDismissDisabled()
        .task {
            try? await Task.sleep(for: .milliseconds(150))
            SoundBox.shared.play(result.won ? .victory : .defeat)
            if result.won { Haptics.success() } else { Haptics.warning() }
            withAnimation(reduceMotion ? .easeOut(duration: 0.3) : .spring(duration: 0.45, bounce: 0.35)) { isRevealed = true }
        }
    }

    private var stats: some View {
        let record = store.matchStats
        return HStack(alignment: .center, spacing: 12) {
            if record.turns > 0 {
                StatPlaque(value: "\(record.turns)", title: record.turns == 1 ? "Turn" : "Turns")
            }
            if let creature = record.bestCreature {
                HStack(spacing: 8) {
                    CardArt(card: creature, width: 58)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Best creature")
                            .font(.body(13, weight: .bold))
                            .foregroundStyle(Theme.brassLight)
                        Text(creature.name)
                            .font(.display(15))
                            .lineLimit(2)
                        Text("\(creature.power ?? "?")/\(creature.toughness ?? "?")")
                            .font(.display(18))
                    }
                    .frame(width: 132, alignment: .leading)
                }
                .padding(28)
                .background { PanelSurface(surface: .wood, radius: 16, seed: 3) }
                .foregroundStyle(Theme.parchment)
                .accessibilityElement(children: .combine)
            }
            if record.lifeTaken > 0 {
                StatPlaque(value: "\(record.lifeTaken)", title: "Life taken")
            }
            if !standings.isEmpty {
                VStack(alignment: .leading, spacing: 3) {
                    ForEach(Array(standings.prefix(4).enumerated()), id: \.offset) { place, name in
                        HStack(spacing: 6) {
                            Text("\(place + 1)")
                                .font(.display(16))
                                .foregroundStyle(place == 0 ? Theme.brassLight : Theme.parchment.opacity(0.6))
                                .frame(width: 14)
                            Medallion(name: name, diameter: 22)
                            Text(name)
                                .font(.body(13, weight: .bold))
                                .lineLimit(1)
                        }
                    }
                }
                .padding(.horizontal, 30)
                .padding(.vertical, 26)
                .background { PanelSurface(surface: .wood, radius: 16, seed: 4) }
                .foregroundStyle(Theme.parchment)
            }
        }
        .frame(minHeight: 100)
    }
}
