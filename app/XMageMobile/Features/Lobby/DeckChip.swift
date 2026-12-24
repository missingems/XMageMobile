import SwiftUI

struct DeckChip: View {
    let id: String
    var caption = "Your deck"
    let action: () -> Void

    @State private var profile: DeckProfile?

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                DeckBoxArt(name: DeckShelf.shared.title(id), colors: profile?.colors ?? [], cover: profile?.cover,
                           width: 38, isRandom: id.isEmpty)
                VStack(alignment: .leading, spacing: 0) {
                    Text(caption)
                        .font(.body(13, weight: .bold))
                        .foregroundStyle(Theme.brassLight)
                    Text(DeckShelf.shared.title(id))
                        .font(.display(16))
                        .foregroundStyle(Theme.parchment)
                        .lineLimit(1)
                }
            }
            .padding(.leading, 6)
            .padding(.trailing, 14)
            .frame(height: 56)
            .background {
                RoundedRectangle(cornerRadius: 14)
                    .fill(Theme.ink.opacity(0.8))
                    .strokeBorder(Theme.brassDark, lineWidth: 1.5)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.press)
        .deckProfile(id, into: $profile)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Change deck")
    }
}
