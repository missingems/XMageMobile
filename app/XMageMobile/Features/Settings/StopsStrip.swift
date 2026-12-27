import SwiftUI

struct StopsStrip: View {
    let title: String
    @Binding var steps: Set<TurnStops.Step>

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.display(17))
                .foregroundStyle(Theme.brassLight)
            HStack(spacing: 4) {
                ForEach(TurnStops.Step.allCases, id: \.self) { step in
                    let isOn = steps.contains(step)
                    Button {
                        SoundBox.shared.play(isOn ? .buttonUp : .buttonPrimary, volume: 0.6)
                        Haptics.tick()
                        withAnimation(.spring(duration: 0.25, bounce: 0.4)) {
                            if isOn { steps.remove(step) } else { steps.insert(step) }
                        }
                    } label: {
                        VStack(spacing: 3) {
                            Image(systemName: isOn ? "hand.raised.fill" : symbol(step))
                                .font(.system(size: 17, weight: .bold))
                                .frame(height: 20)
                            Text(label(step))
                                .font(.body(13, weight: .bold))
                                .lineLimit(2)
                                .multilineTextAlignment(.center)
                                .frame(height: 32)
                        }
                        .foregroundStyle(isOn ? Theme.walnutDark : Theme.parchment.opacity(0.85))
                        .frame(maxWidth: .infinity, minHeight: 66)
                        .background {
                            RoundedRectangle(cornerRadius: 10)
                                .fill(isOn ? AnyShapeStyle(LinearGradient(colors: [Theme.brassLight, Theme.brass], startPoint: .top, endPoint: .bottom))
                                      : AnyShapeStyle(Theme.ink.opacity(0.6)))
                                .strokeBorder(isOn ? Theme.brassLight : Theme.brassDark, lineWidth: 1.5)
                        }
                        .offset(y: isOn ? -2 : 0)
                    }
                    .buttonStyle(.press)
                    .accessibilityLabel("\(title), \(label(step))")
                    .accessibilityAddTraits(isOn ? .isSelected : [])
                }
            }
        }
    }

    private func label(_ step: TurnStops.Step) -> String {
        switch step {
        case .upkeep: "Upkeep"
        case .draw: "Draw"
        case .main1: "Main 1"
        case .beforeCombat: "Before fight"
        case .endOfCombat: "After fight"
        case .main2: "Main 2"
        case .endOfTurn: "Turn end"
        }
    }

    private func symbol(_ step: TurnStops.Step) -> String {
        switch step {
        case .upkeep: "sunrise.fill"
        case .draw: "rectangle.portrait.on.rectangle.portrait.fill"
        case .main1: "sparkles"
        case .beforeCombat: "shield.fill"
        case .endOfCombat: "shield.slash.fill"
        case .main2: "sparkles"
        case .endOfTurn: "moon.fill"
        }
    }
}
