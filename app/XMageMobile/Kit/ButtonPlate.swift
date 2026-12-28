import SwiftUI

struct ButtonPlate: View {
    let role: GameButtonRole
    var radius: CGFloat = 10
    var isPressed = false

    var body: some View {
        CutCorner(size: radius)
            .fill(isPressed ? face.mix(with: .black, by: 0.25) : face)
            .strokeBorder(edge, lineWidth: 1.5)
            .shadow(color: .black.opacity(0.45), radius: isPressed ? 1 : 4, y: isPressed ? 1 : 3)
    }

    private var face: Color {
        switch role {
        case .primary: Theme.accent
        case .secondary: Theme.panelLight
        case .danger: Theme.crimson
        }
    }

    private var edge: Color {
        role == .primary ? Theme.gold.opacity(0.8) : Theme.line
    }
}
