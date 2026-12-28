import SwiftUI

struct ButtonPlate: View {
    let role: GameButtonRole
    var radius: CGFloat = 14
    var isPressed = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius)
        ZStack {
            shape
                .fill(face.mix(with: .black, by: 0.42))
                .offset(y: isPressed ? 0 : 4)
                .shadow(color: .black.opacity(0.35), radius: isPressed ? 1 : 4, y: isPressed ? 1 : 5)
            shape.fill(isPressed ? face.mix(with: .black, by: 0.1) : face)
        }
    }

    private var face: Color {
        switch role {
        case .primary: Theme.accent
        case .secondary: Theme.slateLight
        case .danger: Theme.crimson
        }
    }
}
