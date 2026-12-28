import SwiftUI

struct HUDPlate: View {
    var fill: Color = Theme.panelDark
    var radius: CGFloat = 14
    var edge: Color = Theme.lineDark

    var body: some View {
        CutCorner(size: radius * 0.6)
            .fill(fill)
            .strokeBorder(edge, lineWidth: 1.5)
            .shadow(color: .black.opacity(0.45), radius: 4, y: 2)
    }
}
