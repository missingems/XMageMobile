import SwiftUI

struct PortalScript: View {
    let text: String
    let ball: PortalBall
    var wide: CGFloat = 1.05
    var tall: CGFloat = 0.8
    var lead: CGFloat = 0
    var scale: CGFloat = 1.5

    var body: some View {
        let reach = ball.reach
        Text(text)
            .font(PortalStyle.font(reach.y * scale))
            .multilineTextAlignment(.center)
            .lineSpacing(lead * reach.y)
            .lineLimit(text.contains("\n") ? 2 : 1)
            .minimumScaleFactor(0.2)
            .foregroundStyle(.white)
            .frame(width: reach.x * 2 * wide, height: reach.y * 2 * tall)
    }
}
