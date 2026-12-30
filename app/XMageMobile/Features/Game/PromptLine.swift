import SwiftUI

struct PromptLine: View {
    let text: String
    let unit: CGFloat

    var body: some View {
        Text(text)
            .font(.body(13.5 * unit, weight: .bold))
            .foregroundStyle(Theme.paper)
            .lineLimit(2)
            .minimumScaleFactor(0.75)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 12 * unit)
            .padding(.vertical, 5 * unit)
            .background {
                CutCorner(size: 7 * unit)
                    .fill(Theme.panelDark.opacity(0.92))
                    .strokeBorder(Theme.lineDark, lineWidth: 1)
                    .shadow(color: .black.opacity(0.4), radius: 3, y: 2)
            }
            .id(text)
            .transition(.opacity)
    }
}
