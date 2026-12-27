import SwiftUI

struct StopsPane: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        @Bindable var store = store
        VStack(alignment: .leading, spacing: 8) {
            Text("A raised hand means the game waits for you there. Elsewhere it moves on by itself.")
                .font(.body(14, weight: .semibold))
            StopsStrip(title: "On your turn", steps: $store.stops.yours)
            StopsStrip(title: "On their turns", steps: $store.stops.theirs)
            Toggle("Stop when someone attacks", isOn: $store.stops.attackers)
            Toggle("Stop to choose blockers", isOn: $store.stops.blockers)
            Toggle("Stop when a spell is cast", isOn: $store.stops.stack)
        }
        .font(.body(16, weight: .bold))
        .toggleStyle(.enamel)
        .onChange(of: store.stops) { PlayerProfile.save(store.stops) }
    }
}
