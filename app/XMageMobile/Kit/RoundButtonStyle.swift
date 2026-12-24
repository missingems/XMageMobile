import SwiftUI

struct RoundButtonStyle: ButtonStyle {
    var diameter: CGFloat = 48

    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: diameter * 0.4, weight: .heavy))
            .foregroundStyle(Theme.walnutDark)
            .frame(width: diameter, height: diameter)
            .background {
                ZStack {
                    Circle().fill(Theme.brassDark).offset(y: configuration.isPressed ? 0 : 3)
                    Circle().fill(RadialGradient(colors: [Theme.brassLight, Theme.brass, Theme.brassDark],
                                                 center: .init(x: 0.38, y: 0.3), startRadius: 0, endRadius: diameter * 0.8))
                    Circle().strokeBorder(Theme.walnutDark.opacity(0.55), lineWidth: 1).padding(diameter * 0.09)
                }
                .shadow(color: .black.opacity(0.55), radius: configuration.isPressed ? 2 : 5, y: configuration.isPressed ? 2 : 4)
            }
            .offset(y: configuration.isPressed ? 3 : 0)
            .opacity(isEnabled ? 1 : 0.4)
            .contentShape(.circle)
            .animation(.snappy(duration: 0.12), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, pressed in
                SoundBox.shared.play(pressed ? .buttonDown : .buttonUp)
                if pressed { Haptics.light() }
            }
    }
}

extension ButtonStyle where Self == RoundButtonStyle {
    static var round: RoundButtonStyle { RoundButtonStyle() }
    static func round(_ diameter: CGFloat) -> RoundButtonStyle { RoundButtonStyle(diameter: diameter) }
}
