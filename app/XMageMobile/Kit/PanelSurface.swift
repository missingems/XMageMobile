import SwiftUI

struct PanelSurface: View {
    var surface: GamePanel<EmptyView>.Surface = .panel
    var radius: CGFloat = 18

    var body: some View {
        CutCorner(size: radius)
            .fill(surface == .panel ? Theme.panel : Theme.paper)
            .strokeBorder(surface == .panel ? Theme.line : Theme.lineDark, lineWidth: 1.5)
            .overlay {
                CutCorner(size: radius)
                    .inset(by: 5)
                    .strokeBorder((surface == .panel ? Theme.line : Theme.lineDark).opacity(0.35), lineWidth: 1)
            }
            .shadow(color: .black.opacity(0.5), radius: 14, y: 7)
    }
}
