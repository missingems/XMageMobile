import SwiftUI

struct SignBoard: View {
    var size: CGFloat = 44

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: size * 2.6) {
                chain
                chain
            }
            Text("XMage")
                .font(.display(size))
                .foregroundStyle(LinearGradient(colors: [Theme.brassLight, Theme.brass], startPoint: .top, endPoint: .bottom))
                .shadow(color: .black.opacity(0.9), radius: 0, y: 3)
                .padding(.horizontal, size * 0.9)
                .padding(.vertical, size * 0.16)
                .background { PanelSurface(surface: .wood, radius: 18, seed: 23) }
        }
        .accessibilityElement()
        .accessibilityLabel("XMage")
        .accessibilityAddTraits(.isHeader)
    }

    private var chain: some View {
        VStack(spacing: -3) {
            ForEach(0..<2, id: \.self) { _ in
                Capsule()
                    .strokeBorder(Theme.brassDark, lineWidth: 3)
                    .frame(width: 8, height: 13)
            }
        }
        .padding(.bottom, -5)
        .zIndex(1)
    }
}
