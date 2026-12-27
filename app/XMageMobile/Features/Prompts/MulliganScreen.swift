import SwiftUI

struct MulliganScreen: View {
    let prompt: Prompt
    let onMinimise: () -> Void

    @Environment(GameStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var zoomed: Card?
    @State private var isDealt = false

    var body: some View {
        ZStack {
            RoomBackdrop(dim: 0.2, showsTable: true)
            VStack(spacing: 4) {
                ZStack {
                    Ribbon(title: "Opening Hand", size: 24)
                    HStack {
                        Spacer()
                        CloseButton(symbol: "arrow.down.right.and.arrow.up.left", label: "Look at the table", action: onMinimise)
                    }
                }
                RuleText(prompt.message, size: 16)
                    .fontWeight(.bold)
                    .foregroundStyle(Theme.parchment)
                    .multilineTextAlignment(.center)
                hand
                    .frame(maxHeight: .infinity)
                HStack(spacing: 16) {
                    Button(prompt.yesLabel ?? "Mulligan") {
                        SoundBox.shared.play(.shuffle)
                        store.answer(true)
                    }
                    .buttonStyle(.game(.secondary, size: 20))
                    Spacer()
                    Text("Hold a card to read it.")
                        .font(.body(13, weight: .semibold))
                        .foregroundStyle(Theme.parchment.opacity(0.75))
                    Spacer()
                    Button(prompt.noLabel ?? "Keep") { store.answer(false) }
                        .buttonStyle(.game(.primary, size: 22))
                }
                .padding(.horizontal, 8)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            if let zoomed {
                TableCardZoom(card: zoomed) { self.zoomed = nil }
            }
        }
        .task(id: scenePhase) {
            guard scenePhase == .active, !isDealt else { return }
            try? await Task.sleep(for: .milliseconds(120))
            guard !Task.isCancelled else { return }
            SoundBox.shared.play(.cardDraw)
            withAnimation(reduceMotion ? nil : .spring(duration: 0.45, bounce: 0.25)) { isDealt = true }
        }
    }

    private var hand: some View {
        GeometryReader { proxy in
            let cards = store.game?.hand ?? []
            let count = max(1, cards.count)
            let width = min(170, (proxy.size.height - 30) * 0.716, proxy.size.width / CGFloat(min(count, 4)))
            let step = count > 1 ? min(width + 8, (proxy.size.width - width - 16) / CGFloat(count - 1)) : 0
            ZStack {
                ForEach(Array(cards.enumerated()), id: \.element.id) { index, card in
                    let offset = CGFloat(index) - CGFloat(count - 1) / 2
                    PromptCard(card: card, width: width, onTap: { zoomed = card }, onZoom: { zoomed = card })
                        .rotationEffect(.degrees(isDealt ? Double(offset) * 2.6 : 0), anchor: .bottom)
                        .offset(x: isDealt ? offset * step : 0, y: isDealt ? offset * offset * 2.4 - 4 : proxy.size.height)
                        .zIndex(Double(index))
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
    }
}
