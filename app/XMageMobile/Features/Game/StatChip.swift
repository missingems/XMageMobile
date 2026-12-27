import SwiftUI

struct StatChip: View {
    let symbol: String
    let text: String
    var fill: Color = Theme.ink
    let size: CGFloat

    var body: some View {
        HStack(spacing: size * 0.18) {
            Image(systemName: symbol)
                .font(.system(size: size * 0.75, weight: .bold))
            Text(text)
                .font(.display(size))
                .monospacedDigit()
        }
        .foregroundStyle(Theme.parchment)
        .padding(.horizontal, size * 0.45)
        .padding(.vertical, size * 0.2)
        .background { Capsule().fill(fill.opacity(0.92)).strokeBorder(Theme.brass.opacity(0.8), lineWidth: 1) }
    }
}
