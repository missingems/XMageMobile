import SwiftUI

struct PhaseStrip: View {
    let state: GameState
    let unit: CGFloat

    private var current: GameStep? {
        state.step.flatMap(GameStep.init(rawValue:))?.stripStep
    }

    private var tone: Color {
        state.isMyTurn ? Theme.ember : Theme.rose
    }

    var body: some View {
        VStack(spacing: 2 * unit) {
            HStack(spacing: 2 * unit) {
                ForEach(GameStep.strip, id: \.self) { step in
                    Image(systemName: step.systemImage)
                        .font(.system(size: (step == current ? 11 : 6.5) * unit, weight: .black))
                        .foregroundStyle(step == current ? Theme.ink : Theme.parchment.opacity(0.55))
                        .frame(width: (step == current ? 19 : 9) * unit, height: 19 * unit)
                        .background {
                            if step == current {
                                Circle().fill(tone.gradient).strokeBorder(Theme.brassLight, lineWidth: 1.5)
                            }
                        }
                }
            }
            Text(current.map { "\(state.isMyTurn ? "You" : "Them") · \($0.title) · \(state.turn)" } ?? "Getting ready")
                .font(.display(10.5 * unit))
                .foregroundStyle(Theme.parchment)
        }
        .padding(.horizontal, 7 * unit)
        .padding(.vertical, 3 * unit)
        .background { HUDPlate(fill: Theme.night, radius: 14 * unit) }
        .animation(.snappy, value: current)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(current.map { "\(state.isMyTurn ? "Your" : "Opponent’s") turn \(state.turn), \($0.title)" } ?? "Getting ready")
    }
}
