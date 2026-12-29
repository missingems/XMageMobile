import SwiftUI

struct PortalMulligan: View {
    let prompt: Prompt
    let onMinimise: () -> Void

    @Environment(GameStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var zoomed: Card?
    @State private var isDealt = false

    var body: some View {
        GeometryReader { proxy in
            let k = PortalFrame(proxy.size).k
            ZStack {
                PortalVeil(tint: PortalStyle.accent)
                VStack(spacing: 6 * k) {
                    Text("Opening Hand")
                        .font(PortalStyle.font(max(34 * k, 24)))
                        .accessibilityAddTraits(.isHeader)
                    RuleText(prompt.message, size: max(16 * k, 13))
                        .multilineTextAlignment(.center)
                        .opacity(0.8)
                    hand
                    HStack(spacing: 18 * k) {
                        Button(prompt.yesLabel ?? "Mulligan") {
                            SoundBox.shared.play(.shuffle)
                            store.answer(true)
                        }
                        .buttonStyle(PortalPill(tone: .dark, height: max(50 * k, 44), width: 190 * k))
                        Button(prompt.noLabel ?? "Keep") { store.answer(false) }
                            .buttonStyle(PortalPill(tone: .blue, height: max(50 * k, 44), width: 190 * k))
                    }
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 24 * k)
                .padding(.vertical, 26 * k)
                Button("Look at the table", systemImage: "arrow.down.right.and.arrow.up.left", action: onMinimise)
                    .labelStyle(.iconOnly)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(.white.opacity(0.14), in: .circle)
                    .buttonStyle(PortalPress())
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                    .padding(20 * k)
                if let zoomed {
                    TableCardZoom(card: zoomed) { self.zoomed = nil }
                }
            }
        }
        .ignoresSafeArea()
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
            let width = min((proxy.size.height - 40) * 0.716, proxy.size.width / CGFloat(min(count, 4)), proxy.size.width * 0.24)
            let step = count > 1 ? min(width + 8, (proxy.size.width - width - 16) / CGFloat(count - 1)) : 0
            ZStack {
                ForEach(Array(cards.enumerated()), id: \.element.id) { index, card in
                    let offset = CGFloat(index) - CGFloat(count - 1) / 2
                    PromptCard(card: card, width: width, onTap: { zoomed = card }, onZoom: { zoomed = card })
                        .rotationEffect(.degrees(isDealt ? Double(offset) * 2 : 0), anchor: .bottom)
                        .offset(x: isDealt ? offset * step : 0, y: isDealt ? offset * offset * 2.4 - 6 : proxy.size.height)
                        .zIndex(Double(index))
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
    }
}
