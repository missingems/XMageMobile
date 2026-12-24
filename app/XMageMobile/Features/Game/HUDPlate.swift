import SwiftUI

struct HUDPlate: View {
    var fill: Color = Theme.night
    var radius: CGFloat = 14
    var edge: Color = Theme.brass

    var body: some View {
        RoundedRectangle(cornerRadius: radius)
            .fill(fill.gradient)
            .strokeBorder(edge.gradient, lineWidth: 2)
            .shadow(color: .black.opacity(0.45), radius: 4, y: 3)
    }
}
