import SwiftUI

struct Ribbon: View {
    let title: String
    var size: CGFloat = 20
    var color = Theme.crimson

    var body: some View {
        Text(title)
            .font(.display(size))
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .foregroundStyle(Theme.parchment)
            .shadow(color: .black.opacity(0.55), radius: 0, y: 1.5)
            .padding(.horizontal, size * 1.7)
            .padding(.vertical, size * 0.3)
            .background {
                NineSlice(name: "ui-ribbon") {
                    ZStack {
                        RibbonShape()
                            .fill(LinearGradient(colors: [color, color.mix(with: .black, by: 0.3)], startPoint: .top, endPoint: .bottom))
                        RibbonShape().stroke(Theme.brassRim, lineWidth: 1.8)
                    }
                    .shadow(color: .black.opacity(0.45), radius: 4, y: 3)
                }
            }
            .accessibilityAddTraits(.isHeader)
    }
}
