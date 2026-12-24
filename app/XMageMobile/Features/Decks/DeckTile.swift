import SwiftUI

struct DeckTile: View {
    let deck: DeckSummary
    var width: CGFloat = 108
    var isSelected = false
    let action: () -> Void

    @State private var profile: DeckProfile?

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                DeckBoxArt(name: deck.name, colors: profile?.colors ?? [], cover: profile?.cover, width: width)
                    .shadow(color: .black.opacity(0.55), radius: 8, y: 6)
                    .overlay {
                        if isSelected {
                            RoundedRectangle(cornerRadius: width * 0.09)
                                .strokeBorder(Theme.mint, lineWidth: 3.5)
                                .shadow(color: Theme.mint, radius: 8)
                        }
                    }
                    .overlay(alignment: .topTrailing) {
                        if isSelected {
                            Image(systemName: "checkmark.seal.fill")
                                .font(.system(size: 24, weight: .bold))
                                .foregroundStyle(Theme.ink, Theme.mint)
                                .offset(x: 8, y: -8)
                        }
                    }
                Text(deck.name)
                    .font(.display(14))
                    .foregroundStyle(Theme.parchment)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: width + 18, minHeight: 34, alignment: .top)
                Text(profile.map { "\($0.count) cards" } ?? " ")
                    .font(.body(13, weight: .semibold))
                    .foregroundStyle(Theme.brassLight.opacity(0.85))
            }
            .frame(maxWidth: .infinity)
            .contentShape(.rect)
        }
        .buttonStyle(.press)
        .deckProfile(deck.id, into: $profile)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
