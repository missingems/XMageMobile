import SwiftUI

struct Toast: View {
    let text: String
    var symbol = "bell.fill"

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(Theme.brassDark)
            Text(text)
                .font(.body(15, weight: .semibold))
                .foregroundStyle(Theme.ink)
                .lineLimit(3)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 11)
        .background {
            Capsule()
                .fill(Theme.parchment)
                .strokeBorder(Theme.brassRim, lineWidth: 2.5)
                .shadow(color: .black.opacity(0.5), radius: 10, y: 5)
        }
        .frame(maxWidth: 460)
        .accessibilityAddTraits(.updatesFrequently)
    }
}
