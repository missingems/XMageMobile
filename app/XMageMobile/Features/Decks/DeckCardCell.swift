import SwiftUI

struct DeckCardCell: View {
    let line: DeckLine
    var width: Double = 84
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            DeckCardImage(card: line.deckCard, width: width)
                .shadow(color: .black.opacity(0.55), radius: 5, y: 4)
                .overlay(alignment: .bottomTrailing) {
                    if line.count > 1 {
                        Text("×\(line.count)")
                            .font(.display(14))
                            .foregroundStyle(Theme.walnutDark)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 1)
                            .background(Theme.brassLight, in: .capsule)
                            .overlay { Capsule().strokeBorder(Theme.walnutDark, lineWidth: 1.5) }
                            .offset(x: 4, y: 4)
                    }
                }
        }
        .buttonStyle(.press)
        .accessibilityLabel("\(line.count) \(line.name)")
    }
}
