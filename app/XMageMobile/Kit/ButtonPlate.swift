import SwiftUI

struct ButtonPlate: View {
    let role: GameButtonRole
    var radius: CGFloat = 14
    var isPressed = false

    var body: some View {
        NineSlice(name: "ui-button-\(role.rawValue)\(isPressed ? "-pressed" : "")") {
            let shape = RoundedRectangle(cornerRadius: radius)
            ZStack {
                shape
                    .fill(lip)
                    .offset(y: isPressed ? 0 : 4)
                    .shadow(color: .black.opacity(0.55), radius: isPressed ? 2 : 6, y: isPressed ? 2 : 6)
                shape.fill(LinearGradient(colors: face, startPoint: .top, endPoint: .bottom))
                shape
                    .fill(LinearGradient(colors: [.white.opacity(0.28), .white.opacity(0.02)], startPoint: .top, endPoint: .center))
                    .padding(4)
                shape.strokeBorder(Theme.brassRim, lineWidth: 2.5)
                shape.inset(by: 3).strokeBorder(.black.opacity(0.28), lineWidth: 1)
            }
        }
    }

    private var face: [Color] {
        switch role {
        case .primary: [Color(red: 1.0, green: 0.58, blue: 0.24), Color(red: 0.82, green: 0.31, blue: 0.09)]
        case .secondary: [Theme.slateLight, Color(red: 0.14, green: 0.25, blue: 0.29)]
        case .danger: [Color(red: 0.86, green: 0.28, blue: 0.33), Color(red: 0.54, green: 0.11, blue: 0.17)]
        }
    }

    private var lip: Color {
        switch role {
        case .primary: Color(red: 0.46, green: 0.16, blue: 0.05)
        case .secondary: Theme.ink
        case .danger: Color(red: 0.30, green: 0.05, blue: 0.09)
        }
    }
}
