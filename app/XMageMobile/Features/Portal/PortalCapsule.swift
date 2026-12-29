import SwiftUI

struct PortalCapsule: View {
    let text: String
    let size: CGFloat
    var color = Color.white

    var body: some View {
        Text(text)
            .font(PortalStyle.font(size))
            .foregroundStyle(color)
            .contentTransition(.numericText())
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, size * 0.38)
            .padding(.vertical, size * 0.08)
            .background(PortalStyle.capsule, in: .capsule)
    }
}
