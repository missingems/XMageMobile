import SwiftUI

struct PromptLine: View {
    let text: String
    let unit: CGFloat

    var body: some View {
        Text(text)
            .font(.system(size: 12.5 * unit, weight: .bold, design: .rounded))
            .foregroundStyle(Theme.ink)
            .lineLimit(2)
            .minimumScaleFactor(0.75)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 12 * unit)
            .padding(.vertical, 5 * unit)
            .background {
                Capsule()
                    .fill(Theme.parchment.gradient)
                    .strokeBorder(Theme.brass.gradient, lineWidth: 2)
                    .shadow(color: .black.opacity(0.4), radius: 3, y: 2)
            }
            .id(text)
            .transition(.opacity)
    }
}
