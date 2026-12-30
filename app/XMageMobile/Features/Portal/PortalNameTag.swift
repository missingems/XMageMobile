import SwiftUI

struct PortalNameTag: View {
    let name: String
    let k: CGFloat

    var body: some View {
        Text(name)
            .font(PortalStyle.font(max(17 * k, 14)))
            .foregroundStyle(.white)
            .padding(.horizontal, 14 * k)
            .padding(.vertical, 6 * k)
            .background(PortalStyle.capsule, in: .capsule)
    }
}
