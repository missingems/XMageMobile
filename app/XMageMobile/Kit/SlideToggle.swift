import SwiftUI

struct SlideToggle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button {
            SoundBox.shared.play(.buttonPrimary, volume: 0.6)
            Haptics.rigid(0.8)
            withAnimation(.spring(duration: 0.28, bounce: 0.35)) { configuration.isOn.toggle() }
        } label: {
            HStack(spacing: 12) {
                configuration.label
                Spacer(minLength: 8)
                ZStack(alignment: configuration.isOn ? .trailing : .leading) {
                    Capsule()
                        .fill(configuration.isOn ? Color(red: 0.16, green: 0.55, blue: 0.43) : Theme.ink.opacity(0.8))
                        .strokeBorder(Theme.edge, lineWidth: 1)
                        .frame(width: 62, height: 32)
                    Circle()
                        .fill(Theme.paper)
                        .frame(width: 28, height: 28)
                        .shadow(color: .black.opacity(0.5), radius: 2, y: 2)
                        .padding(.horizontal, 2)
                }
            }
            .frame(minHeight: 44)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityRepresentation {
            Toggle(isOn: configuration.$isOn) { configuration.label }
        }
    }
}

extension ToggleStyle where Self == SlideToggle {
    static var slide: SlideToggle { SlideToggle() }
}
