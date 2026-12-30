import SwiftUI

struct PortalCapsule: View {
    let text: String
    let size: CGFloat
    var label: Text?

    var body: some View {
        (label ?? Text(text))
            .font(PortalStyle.font(size))
            .foregroundStyle(.white)
            .contentTransition(.numericText())
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, size * 0.38)
            .padding(.vertical, size * 0.08)
            .background(PortalStyle.capsule, in: .capsule)
    }
}
