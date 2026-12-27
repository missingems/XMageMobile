import SwiftUI

struct ChoicePlaque: View {
    let title: String
    let subtitle: String
    let symbol: String
    let role: GameButtonRole
    var height: CGFloat = 86
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                ZStack {
                    Circle().fill(Theme.ink.opacity(0.35))
                    Circle().strokeBorder(Theme.brassRim, lineWidth: 3)
                    Image(systemName: symbol)
                        .font(.system(size: height * 0.26, weight: .bold))
                        .foregroundStyle(Theme.brassLight)
                }
                .frame(width: height * 0.66, height: height * 0.66)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.display(height * 0.29))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    Text(subtitle)
                        .font(.body(max(13, height * 0.165), weight: .semibold))
                        .opacity(0.85)
                        .lineLimit(1)
                        .minimumScaleFactor(0.9)
                }
                .shadow(color: .black.opacity(0.5), radius: 0, y: 1.5)
                Spacer(minLength: 0)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity, minHeight: height, maxHeight: height)
            .background { plate }
            .contentShape(.rect)
        }
        .buttonStyle(.press)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var plate: some View {
        if role == .danger {
            PanelSurface(surface: .wood, radius: 20, seed: 57)
        } else {
            ButtonPlate(role: role, radius: 20)
        }
    }
}
