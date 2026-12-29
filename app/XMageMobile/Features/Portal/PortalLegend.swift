import SwiftUI

struct PortalLegend: View {
    let title: String
    let isMine: Bool
    let size: CGFloat
    var isPulsing = false
    var opensList = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if isPulsing, !reduceMotion {
            words.phaseAnimator([1, 0.35]) { view, glow in
                view.opacity(glow)
            } animation: { _ in .easeInOut(duration: 0.9) }
        } else {
            words
        }
    }

    private var words: some View {
        HStack(spacing: size * 0.4) {
            if opensList {
                Image(systemName: "chevron.left")
                    .font(.system(size: size * 0.62, weight: .bold))
                    .accessibilityHidden(true)
            }
            Text(title)
                .font(PortalStyle.font(size, strong: false))
        }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .foregroundStyle(isMine ? Color(red: 0.86, green: 0.95, blue: 1) : Color(red: 1, green: 0.90, blue: 0.87))
            .shadow(color: (isMine ? PortalStyle.accent : PortalStyle.danger).opacity(0.9), radius: size * 0.22)
    }
}
