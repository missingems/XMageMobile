import SwiftUI

struct EnamelToggle: ToggleStyle {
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
                        .strokeBorder(Theme.brassRim, lineWidth: 2)
                        .frame(width: 62, height: 32)
                    Circle()
                        .fill(RadialGradient(colors: [Theme.brassLight, Theme.brass, Theme.brassDark],
                                             center: .init(x: 0.35, y: 0.3), startRadius: 0, endRadius: 20))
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

extension ToggleStyle where Self == EnamelToggle {
    static var enamel: EnamelToggle { EnamelToggle() }
}
