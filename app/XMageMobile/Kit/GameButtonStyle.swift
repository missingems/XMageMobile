import SwiftUI

struct GameButtonStyle: ButtonStyle {
    var role: GameButtonRole = .primary
    var size: CGFloat = 19

    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.display(size))
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .foregroundStyle(role == .secondary ? Theme.parchment : .white)
            .shadow(color: .black.opacity(0.5), radius: 0, y: 1.5)
            .padding(.horizontal, size * 1.1)
            .frame(minHeight: max(44, size * 2.3))
            .background { ButtonPlate(role: role, radius: size * 0.7, isPressed: configuration.isPressed) }
            .offset(y: configuration.isPressed ? 4 : 0)
            .padding(.bottom, 4)
            .saturation(isEnabled ? 1 : 0.15)
            .brightness(isEnabled ? 0 : -0.12)
            .contentShape(.rect)
            .animation(.snappy(duration: 0.12), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, pressed in
                SoundBox.shared.play(pressed ? .buttonDown : (role == .primary ? .buttonPrimary : .buttonUp))
                if pressed { Haptics.light() } else { Haptics.rigid(0.7) }
            }
    }
}

extension ButtonStyle where Self == GameButtonStyle {
    static var game: GameButtonStyle { GameButtonStyle() }
    static func game(_ role: GameButtonRole, size: CGFloat = 19) -> GameButtonStyle { GameButtonStyle(role: role, size: size) }
}
