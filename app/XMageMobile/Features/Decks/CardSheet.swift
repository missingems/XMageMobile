import SwiftUI

struct CardSheet: View {
    let card: DeckCard

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            GeometryReader { proxy in
                DeckCardImage(card: card, width: max(80, min(360, proxy.size.width - 32, (proxy.size.height - 24) / 1.396)))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .navigationTitle(card.name)
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close", systemImage: "xmark") { dismiss() } }
            }
        }
    }
}
