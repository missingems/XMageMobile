import SwiftUI

struct GameButtonStyle: ButtonStyle {
    var role: GameButtonRole = .primary
    var size: CGFloat = 19

    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.display(size))
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.45), radius: 0, y: 1.5)
            .padding(.horizontal, size * 1.1)
            .padding(.vertical, size * 0.55)
            .background { plate(configuration.isPressed) }
            .offset(y: configuration.isPressed ? 3 : 0)
            .saturation(isEnabled ? 1 : 0.2)
            .opacity(isEnabled ? 1 : 0.6)
            .animation(.snappy(duration: 0.12), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, pressed in
                SoundBox.shared.play(pressed ? .buttonDown : (role == .primary ? .buttonPrimary : .buttonUp))
                if pressed { Haptics.light() } else { Haptics.rigid(0.7) }
            }
    }

    private var face: Color {
        switch role {
        case .primary: Theme.ember
        case .secondary: Theme.slate
        case .danger: Theme.rose
        }
    }

    private func plate(_ pressed: Bool) -> some View {
        RoundedRectangle(cornerRadius: size * 0.75)
            .fill(face.gradient)
            .strokeBorder(Theme.brass.gradient, lineWidth: 2.5)
            .shadow(color: .black.opacity(0.5), radius: pressed ? 1 : 4, y: pressed ? 1 : 4)
    }
}

extension ButtonStyle where Self == GameButtonStyle {
    static var game: GameButtonStyle { GameButtonStyle() }
    static func game(_ role: GameButtonRole, size: CGFloat = 19) -> GameButtonStyle { GameButtonStyle(role: role, size: size) }
}
