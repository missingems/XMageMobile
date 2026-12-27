import SwiftUI

struct TableMenuButton: View {
    let unit: CGFloat
    let revealed: [RevealedGroup]
    let onLog: () -> Void
    let onConcede: () -> Void
    let onReveal: (RevealedGroup) -> Void

    @Environment(GameStore.self) private var store
    @AppStorage("muteSounds") private var muted = false

    var body: some View {
        Menu {
            Button("Game Log", systemImage: "text.book.closed", action: onLog)
            if !revealed.isEmpty {
                Menu("Revealed Cards", systemImage: "eye") {
                    ForEach(revealed.reversed()) { group in
                        Button(group.heading) { onReveal(group) }
                    }
                }
            }
            Menu("Skip Ahead", systemImage: "forward.end.alt") {
                Button("To Next Turn") { store.perform(.passUntilNextTurn) }
                Button("To End of Turn") { store.perform(.passUntilEndOfTurn) }
                Button("To Next Main Phase") { store.perform(.passUntilNextMain) }
                Button("Until Stack Resolves") { store.perform(.passUntilStackResolved) }
                    .disabled(store.game?.stack.isEmpty ?? true)
                Button("To My Next Turn") { store.perform(.passUntilMyNextTurn) }
                Divider()
                Button("Stop Skipping") { store.perform(.cancelPasses) }
            }
            Menu("Stops", systemImage: "hand.raised") {
                stops("My Turn", \.yours)
                stops("Their Turn", \.theirs)
                Toggle("Attackers", isOn: binding(\.attackers))
                Toggle("Blockers", isOn: binding(\.blockers))
                Toggle("Spells on the Stack", isOn: binding(\.stack))
            }
            Button("Undo", systemImage: "arrow.uturn.backward") { store.perform(.undo) }
            Toggle("Mute Sounds", systemImage: "speaker.slash", isOn: $muted)
            Divider()
            Button("Concede", systemImage: "flag.slash", role: .destructive, action: onConcede)
            Button("Leave Game", systemImage: "rectangle.portrait.and.arrow.right") { store.leaveGame() }
        } label: {
            RoundIcon(symbol: "line.3.horizontal", unit: unit)
        }
        .accessibilityLabel("Game Menu")
    }

    private func stops(_ title: String, _ path: WritableKeyPath<TurnStops, Set<TurnStops.Step>>) -> some View {
        Menu(title) {
            ForEach(TurnStops.Step.allCases, id: \.self) { step in
                Toggle(name(step), isOn: Binding {
                    store.stops[keyPath: path].contains(step)
                } set: { on in
                    if on {
                        store.stops[keyPath: path].insert(step)
                    } else {
                        store.stops[keyPath: path].remove(step)
                    }
                })
            }
        }
    }

    private func binding(_ path: WritableKeyPath<TurnStops, Bool>) -> Binding<Bool> {
        Binding {
            store.stops[keyPath: path]
        } set: {
            store.stops[keyPath: path] = $0
        }
    }

    private func name(_ step: TurnStops.Step) -> String {
        switch step {
        case .upkeep: "Upkeep"
        case .draw: "Draw"
        case .main1: "First Main"
        case .beforeCombat: "Before Combat"
        case .endOfCombat: "End of Combat"
        case .main2: "Second Main"
        case .endOfTurn: "End of Turn"
        }
    }
}
