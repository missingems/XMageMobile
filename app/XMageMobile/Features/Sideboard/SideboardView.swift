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
    private var isChanged: Bool { main != Self.sorted(session.main) }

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
        ZStack {
            RoomBackdrop(dim: 0.25)
            VStack(spacing: 8) {
                header
                HStack(spacing: 12) {
                    SideboardPile(title: "Main Deck", cards: main,
                                  onMove: { move($0, toSideboard: true) }, onZoom: { zoomed = $0 })
                    SideboardPile(title: "Sideboard", cards: side, emptyText: "This deck has no sideboard.",
                                  onMove: { move($0, toSideboard: false) }, onZoom: { zoomed = $0 })
                        .frame(width: 260)
                }
                Text(problem ?? store.sideboardMessage ?? "Tap a card to move one copy. Hold to read it.")
                    .font(.body(13, weight: .bold))
                    .foregroundStyle(problem == nil && store.sideboardMessage == nil ? Theme.parchment.opacity(0.75) : Theme.rose)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            if let zoomed {
                CardZoom(card: zoomed) { self.zoomed = nil }
            }
            if confirmsLeave {
                LeaveMatchPanel(onStay: { confirmsLeave = false }, onLeave: { store.leaveGame() })
            }
        }
        .presentationBackground(Theme.ink)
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

    private var header: some View {
        ZStack {
            VStack(spacing: 0) {
                Ribbon(title: "Sideboarding", size: 20)
                HStack(spacing: 6) {
                    if let previous = session.previousGame {
                        Text(previous.won ? "You won that one ·" : "They took that one ·")
                    }
                    Image(systemName: "hourglass")
                    Text(timerInterval: Date.now...max(session.deadline, .now), countsDown: true)
                        .monospacedDigit()
                        .frame(width: 44, alignment: .leading)
                }
                .font(.body(13, weight: .bold))
                .foregroundStyle(Theme.brassLight)
            }
            HStack {
                CloseButton(label: "Leave match") { confirmsLeave = true }
                Spacer()
                Button(store.isSubmittingDeck ? "Sending…" : isChanged ? "Ready" : "Keep Deck", action: submit)
                    .buttonStyle(.game(.primary, size: 18))
                    .disabled(problem != nil || store.isSubmittingDeck)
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
