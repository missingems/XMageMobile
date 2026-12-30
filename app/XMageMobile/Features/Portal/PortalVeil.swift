import SwiftUI

struct PortalVeil: View {
    var tint = Color.clear

    var body: some View {
        ZStack {
            Rectangle().fill(.ultraThinMaterial)
            Color(red: 0.04, green: 0.05, blue: 0.09).opacity(0.62)
            RadialGradient(colors: [tint.opacity(0.42), .clear], center: .init(x: 0.5, y: 0.3), startRadius: 0, endRadius: 420)
        }
        .environment(\.colorScheme, .dark)
        .contentShape(.rect)
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}
