import SwiftUI

struct RandomDeckTile: View {
    var width: CGFloat = 108
    var isSelected = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                DeckBoxArt(name: "Surprise", width: width, isRandom: true)
                    .overlay {
                        if isSelected {
                            RoundedRectangle(cornerRadius: width * 0.09).strokeBorder(Theme.mint, lineWidth: 3.5)
                        }
                    }
                Text("Surprise Me")
                    .font(.display(14))
                    .foregroundStyle(Theme.parchment)
                    .frame(minHeight: 34, alignment: .top)
                Text("Any deck")
                    .font(.body(13, weight: .semibold))
                    .foregroundStyle(Theme.brassLight.opacity(0.85))
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.press)
    }
}
