import SwiftUI

struct StatPlaque: View {
    let value: String
    let title: String

    var body: some View {
        VStack(spacing: 0) {
            Text(value)
                .font(.display(34))
            Text(title)
                .font(.body(13, weight: .bold))
                .foregroundStyle(Theme.brassLight)
        }
        .padding(.horizontal, 30)
        .padding(.vertical, 24)
        .frame(minWidth: 112)
        .background { PanelSurface(surface: .wood, radius: 16, seed: 2) }
        .foregroundStyle(Theme.parchment)
        .accessibilityElement(children: .combine)
    }
}
