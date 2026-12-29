import SwiftUI

struct TableMenuButton: View {
    let unit: CGFloat
    let revealed: [RevealedGroup]
    let onLog: () -> Void
    let onConcede: () -> Void
    let onLeave: () -> Void
    let onReveal: (RevealedGroup) -> Void

    var body: some View {
        Menu {
            TableMenuItems(revealed: revealed, onLog: onLog, onConcede: onConcede, onLeave: onLeave, onReveal: onReveal)
        } label: {
            RoundIcon(symbol: "line.3.horizontal", unit: unit)
        }
        .accessibilityLabel("Game Menu")
    }
}
