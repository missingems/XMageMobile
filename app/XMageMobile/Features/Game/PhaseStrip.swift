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
                    let isCurrent = step == current
                    ZStack {
                        Circle()
                            .fill(tone.gradient)
                            .strokeBorder(Theme.brassLight, lineWidth: 1.5)
                            .opacity(isCurrent ? 1 : 0)
                        Image(systemName: step.systemImage)
                            .foregroundStyle(Theme.parchment)
                            .opacity(isCurrent ? 0 : 0.55)
                        Image(systemName: step.systemImage)
                            .foregroundStyle(Theme.ink)
                            .opacity(isCurrent ? 1 : 0)
                    }
                    .font(.system(size: 11 * unit, weight: .black))
                    .frame(width: 19 * unit, height: 19 * unit)
                    .scaleEffect(isCurrent ? 1 : 0.6)
                    .frame(width: (isCurrent ? 19 : 9) * unit)
                }
            }
            Text(current.map { "\(state.isMyTurn ? "You" : "Them") · \($0.title) · \(state.turn)" } ?? "Getting ready")
                .font(.display(10.5 * unit))
                .foregroundStyle(Theme.parchment)
                .contentTransition(.identity)
                .transaction { $0.animation = nil }
        }
        .padding(.horizontal, 7 * unit)
        .padding(.vertical, 3 * unit)
        .background { HUDPlate(fill: Theme.night, radius: 14 * unit) }
        .animation(.snappy, value: current)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(current.map { "\(state.isMyTurn ? "Your" : "Opponent’s") turn \(state.turn), \($0.title)" } ?? "Getting ready")
    }
}
