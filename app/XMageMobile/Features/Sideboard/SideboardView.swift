import SwiftUI

struct SideboardView: View {
    let session: SideboardSession

    @Environment(GameStore.self) private var store
    @State private var main: [DeckCard]
    @State private var side: [DeckCard]
    @State private var confirmsLeave = false
    @State private var zoomed: DeckCard?

    private static let sideboardLimit = 15
    private static let autoSubmitLead: TimeInterval = 15

    init(session: SideboardSession) {
        self.session = session
        _main = State(initialValue: Self.sorted(session.main))
        _side = State(initialValue: Self.sorted(session.sideboard))
    }

    private var mainCount: Int { main.reduce(0) { $0 + $1.count } }
    private var sideCount: Int { side.reduce(0) { $0 + $1.count } }

    private var problem: String? {
        if mainCount < session.mainCount {
            return "Your main deck needs at least \(session.mainCount) cards."
        }
        if sideCount > Self.sideboardLimit {
            return "Your sideboard can hold at most \(Self.sideboardLimit) cards."
        }
        return nil
    }

    var body: some View {
        GeometryReader { proxy in
            let k = PortalFrame(proxy.size).k
            ZStack {
                PortalVeil(tint: PortalStyle.accent)
                VStack(spacing: 18 * k) {
                    header(k)
                    HStack(alignment: .top, spacing: 28 * k) {
                        SideboardPile(title: "Main Deck", cards: main, unit: k,
                                      onMove: { move($0, toSideboard: true) }, onZoom: { zoomed = $0 })
                        Rectangle().fill(.white.opacity(0.14)).frame(width: 1)
                        SideboardPile(title: "Sideboard", cards: side, unit: k, emptyText: "No sideboard",
                                      onMove: { move($0, toSideboard: false) }, onZoom: { zoomed = $0 })
                            .frame(width: max(74 * k, 54) * 3 + 20 * k)
                    }
                    Text(problem ?? store.sideboardMessage ?? "Tap a card to swap it. Hold to read it.")
                        .font(.system(size: max(15 * k, 13), weight: .medium))
                        .foregroundStyle(problem == nil && store.sideboardMessage == nil ? .white.opacity(0.6) : PortalStyle.danger)
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 32 * k)
                .padding(.top, 24 * k)
                .padding(.bottom, 20 * k)
                if let zoomed {
                    CardZoom(card: zoomed) { self.zoomed = nil }
                }
            }
        }
        .ignoresSafeArea()
        .leaveMatchAlert(isPresented: $confirmsLeave, onLeave: store.leaveGame)
        .presentationBackground(.clear)
        .interactiveDismissDisabled()
        .task(id: session.deadline) {
            let wait = session.deadline.timeIntervalSinceNow - Self.autoSubmitLead
            if wait > 0 {
                try? await Task.sleep(for: .seconds(wait))
            }
            guard !Task.isCancelled, !store.isSubmittingDeck else { return }
            if problem == nil {
                submit()
            } else {
                store.submitSideboard(main: session.main, sideboard: session.sideboard)
            }
        }
    }

    private func header(_ k: CGFloat) -> some View {
        ZStack {
            VStack(spacing: 4 * k) {
                Text("Sideboarding")
                    .font(PortalStyle.font(max(34 * k, 24)))
                    .accessibilityAddTraits(.isHeader)
                HStack(spacing: 6 * k) {
                    if let previous = session.previousGame {
                        Text(previous.won ? "You won the last game" : "You lost the last game")
                        Text("·")
                    }
                    Text(timerInterval: Date.now...max(session.deadline, .now), countsDown: true)
                        .monospacedDigit()
                }
                .font(.system(size: max(16 * k, 13), weight: .medium))
                .opacity(0.8)
                .fixedSize()
            }
            HStack(spacing: 12 * k) {
                Spacer()
                Button("Leave") { confirmsLeave = true }
                    .buttonStyle(PortalPill(tone: .dark, height: max(46 * k, 40), width: max(120 * k, 92)))
                Button(store.isSubmittingDeck ? "Sending…" : "Ready", action: submit)
                    .buttonStyle(PortalPill(tone: .blue, height: max(46 * k, 40), width: max(120 * k, 92)))
                    .disabled(problem != nil || store.isSubmittingDeck)
                    .opacity(problem != nil || store.isSubmittingDeck ? 0.45 : 1)
            }
        }
    }

    private func submit() {
        store.submitSideboard(main: main, sideboard: side)
    }

    private func move(_ card: DeckCard, toSideboard: Bool) {
        var source = toSideboard ? main : side
        var target = toSideboard ? side : main
        guard let index = source.firstIndex(where: { $0.id == card.id }) else { return }
        source[index].count -= 1
        if source[index].count == 0 {
            source.remove(at: index)
        }
        if let existing = target.firstIndex(where: { $0.id == card.id }) {
            target[existing].count += 1
        } else {
            var moved = card
            moved.count = 1
            target = Self.sorted(target + [moved])
        }
        withAnimation {
            main = toSideboard ? source : target
            side = toSideboard ? target : source
        }
    }

    private static func sorted(_ cards: [DeckCard]) -> [DeckCard] {
        cards.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}
