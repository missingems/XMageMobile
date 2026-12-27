import SwiftUI

struct GameOverView: View {
    let result: GameResult
    let onRematch: (() -> Void)?
    let onLeave: () -> Void

    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Theme.ink.opacity(0.65).ignoresSafeArea()
            GamePanel {
                VStack(spacing: 12) {
                    Image(systemName: result.won ? "trophy.fill" : "flag.fill")
                        .font(.system(size: 44))
                        .foregroundStyle(result.won ? Theme.brassLight : Theme.parchment.opacity(0.7))
                    Text(result.won ? "Victory" : "Defeat")
                        .font(.display(38))
                        .foregroundStyle(result.won ? Theme.brassLight : Theme.parchment)
                    if !result.summary.isEmpty {
                        Text(result.summary)
                            .font(.system(.callout, design: .rounded))
                            .multilineTextAlignment(.center)
                            .lineLimit(4)
                    }
                    HStack(spacing: 10) {
                        if let onRematch {
                            Button("Play Again", action: onRematch).buttonStyle(.game)
                        }
                        Button("Lobby", action: onLeave).buttonStyle(.game(onRematch == nil ? .primary : .secondary))
                    }
                }
                .frame(width: 300)
            }
            .scaleEffect(shown || reduceMotion ? 1 : 0.7)
            .opacity(shown ? 1 : 0)
        }
        .accessibilityAddTraits(.isModal)
        .onAppear {
            withAnimation(.spring(duration: 0.4, bounce: 0.3)) { shown = true }
            SoundBox.shared.play(result.won ? .victory : .defeat)
            if result.won { Haptics.success() } else { Haptics.warning() }
        }
    }
}
