import SwiftUI

struct PortalResult: View {
    let result: GameResult
    let onRematch: (() -> Void)?
    let onLeave: () -> Void

    @Environment(GameStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isRevealed = false

    var body: some View {
        GeometryReader { proxy in
            let k = PortalFrame(proxy.size).k
            let record = store.matchStats
            ZStack {
                PortalVeil(tint: result.won ? PortalStyle.accent : PortalStyle.danger)
                VStack(spacing: 14 * k) {
                    Text(result.won ? "Victory" : "Defeat")
                        .font(PortalStyle.font(92 * k))
                        .shadow(color: result.won ? PortalStyle.accent : PortalStyle.danger, radius: 26 * k)
                        .scaleEffect(isRevealed || reduceMotion ? 1 : 1.6)
                        .opacity(isRevealed ? 1 : 0)
                        .accessibilityAddTraits(.isHeader)
                    if !result.summary.isEmpty {
                        RuleText(result.summary, size: max(17 * k, 13))
                            .multilineTextAlignment(.center)
                            .lineLimit(3)
                            .opacity(0.8)
                    }
                    HStack(spacing: 44 * k) {
                        if record.turns > 0 { figure("\(record.turns)", record.turns == 1 ? "Turn" : "Turns", k: k) }
                        if let creature = record.bestCreature {
                            VStack(spacing: 8 * k) {
                                CardArt(card: creature, width: 112 * k)
                                    .shadow(color: .black.opacity(0.5), radius: 10 * k, y: 6 * k)
                                Text("Best creature").font(PortalStyle.font(max(15 * k, 12), strong: false)).opacity(0.7)
                            }
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel("Best creature, \(creature.name)")
                        }
                        if record.lifeTaken > 0 { figure("\(record.lifeTaken)", "Life taken", k: k) }
                    }
                    .padding(.vertical, 16 * k)
                    .opacity(isRevealed ? 1 : 0)
                    HStack(spacing: 18 * k) {
                        Button("Leave", action: onLeave)
                            .buttonStyle(PortalPill(tone: onRematch == nil ? .blue : .dark, height: max(50 * k, 44), width: 190 * k))
                        if let onRematch {
                            Button("Rematch", action: onRematch)
                                .buttonStyle(PortalPill(tone: .blue, height: max(50 * k, 44), width: 190 * k))
                        }
                    }
                }
                .foregroundStyle(.white)
                .padding(24 * k)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .ignoresSafeArea()
        .task {
            try? await Task.sleep(for: .milliseconds(150))
            SoundBox.shared.play(result.won ? .victory : .defeat)
            if result.won { Haptics.success() } else { Haptics.warning() }
            withAnimation(reduceMotion ? .easeOut(duration: 0.3) : .spring(duration: 0.45, bounce: 0.3)) { isRevealed = true }
        }
    }

    private func figure(_ value: String, _ title: String, k: CGFloat) -> some View {
        VStack(spacing: 2 * k) {
            Text(value).font(PortalStyle.font(56 * k))
            Text(title).font(PortalStyle.font(max(15 * k, 12), strong: false)).opacity(0.7)
        }
        .frame(minWidth: 110 * k)
        .accessibilityElement(children: .combine)
    }
}
