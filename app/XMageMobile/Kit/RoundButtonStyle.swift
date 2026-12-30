import SwiftUI

struct RoundButtonStyle: ButtonStyle {
    var diameter: CGFloat = 48

    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: diameter * 0.4, weight: .heavy))
            .foregroundStyle(Theme.paper)
            .frame(width: diameter, height: diameter)
            .background {
                ZStack {
                    Circle().fill(Theme.panelDark).offset(y: configuration.isPressed ? 0 : 3)
                    Circle().fill(Theme.slateLight)
                }
                .shadow(color: .black.opacity(0.35), radius: 4, y: 3)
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
