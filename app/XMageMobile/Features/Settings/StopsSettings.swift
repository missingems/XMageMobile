import SwiftUI

struct StopsSettings: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        @Bindable var store = store
        Group {
            Section("Stop on Your Turn") { steps($store.stops.yours) }
            Section("Stop on Their Turns") { steps($store.stops.theirs) }
            Section("Always Stop") {
                Toggle("Attacks", isOn: $store.stops.attackers)
                Toggle("Choosing Blockers", isOn: $store.stops.blockers)
                Toggle("Spells", isOn: $store.stops.stack)
            }
        }
        .onChange(of: store.stops) { PlayerProfile.save(store.stops) }
    }

    private func steps(_ steps: Binding<Set<TurnStops.Step>>) -> some View {
        ForEach(TurnStops.Step.allCases, id: \.self) { step in
            Toggle(step.title, isOn: Binding(get: { steps.wrappedValue.contains(step) }, set: { isOn in
                if isOn { steps.wrappedValue.insert(step) } else { steps.wrappedValue.remove(step) }
            }))
        }
    }
}
