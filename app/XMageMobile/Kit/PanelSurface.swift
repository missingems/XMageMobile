import SwiftUI

struct PanelSurface: View {
    var surface: GamePanel<EmptyView>.Surface = .panel
    var radius: CGFloat = 22

    var body: some View {
        RoundedRectangle(cornerRadius: radius)
            .fill(surface == .panel ? Theme.panel : Theme.paper)
            .strokeBorder(surface == .panel ? Theme.edge : Theme.paperDark, lineWidth: 1)
            .shadow(color: .black.opacity(0.4), radius: 12, y: 6)
    }
}
