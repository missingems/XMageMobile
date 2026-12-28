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
            .foregroundStyle(role == .primary && isEnabled ? Theme.panelDark : Theme.paper)
            .padding(.horizontal, size * 1.1)
            .frame(minHeight: max(44, size * 2.3))
            .background { ButtonPlate(role: isEnabled ? role : .secondary, radius: size * 0.7, isPressed: configuration.isPressed) }
            .offset(y: configuration.isPressed ? 4 : 0)
            .padding(.bottom, 4)
            .opacity(isEnabled ? 1 : 0.5)
            .contentShape(.rect)
            .animation(.snappy(duration: 0.12), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, pressed in
                SoundBox.shared.play(pressed ? .buttonDown : (role == .primary && isEnabled ? .buttonPrimary : .buttonUp))
                if pressed { Haptics.light() } else { Haptics.rigid(0.7) }
            }
    }
}

extension ButtonStyle where Self == GameButtonStyle {
    static var game: GameButtonStyle { GameButtonStyle() }
    static func game(_ role: GameButtonRole, size: CGFloat = 19) -> GameButtonStyle { GameButtonStyle(role: role, size: size) }
}
