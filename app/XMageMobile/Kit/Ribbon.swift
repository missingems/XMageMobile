import SwiftUI

struct Ribbon: View {
    let title: String
    var size: CGFloat = 20
    var color = Theme.panelLight

    var body: some View {
        Text(title)
            .font(.display(size))
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .foregroundStyle(Theme.paper)
            .padding(.horizontal, size * 1.3)
            .padding(.vertical, size * 0.45)
            .background {
                CutCorner(size: size * 0.45)
                    .fill(color)
                    .strokeBorder(Theme.line, lineWidth: 1)
                    .shadow(color: .black.opacity(0.3), radius: 4, y: 3)
            }
            .accessibilityAddTraits(.isHeader)
    }
}
