import SwiftUI

struct NewTableSheet: View {
    @Environment(GameStore.self) private var store
    @Environment(BrowserRouter.self) private var router
    @Environment(\.dismiss) private var dismiss
    @AppStorage("tableFormat") private var storedFormat = ""
    @State private var draft = TableDraft(format: FormatRules.pinned[0])

    var body: some View {
        let limits = store.seatLimits(for: draft.format)
        NavigationStack {
            Form {
                TextField("Name", text: $draft.name, prompt: Text("\(store.username ?? PlayerProfile.name)’s table"))
                Picker("Format", selection: $draft.format) {
                    ForEach(formats, id: \.self) { Text(OnlineTable.formatName($0)).tag($0) }
                }
                Picker("Players", selection: $draft.seats) {
                    ForEach(Array(limits), id: \.self) { Text($0, format: .number).tag($0) }
                }
                if store.allowsComputer {
                    Picker("Computer Players", selection: $draft.computers) {
                        ForEach(0..<max(1, draft.seats), id: \.self) { Text($0, format: .number).tag($0) }
                    }
                }
                Picker("Match", selection: $draft.bestOf) {
                    Text("One Game").tag(1)
                    Text("Best of 3").tag(3)
                }
                Picker("Time per Player", selection: $draft.minutes) {
                    ForEach(TableDraft.clocks, id: \.self) { minutes in
                        Text(minutes == 0 ? "No Limit" : "\(minutes) Minutes").tag(minutes)
                    }
                }
                Toggle("Ranked", isOn: $draft.isRanked).disabled(!draft.canBeRanked)
                SecureField("Password (Optional)", text: $draft.password)
            }
            .navigationTitle("New Table")
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel", systemImage: "xmark", role: .cancel) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Choose Deck", action: create) }
            }
        }
        .onAppear {
            if case let .format(type) = router.place, formats.contains(type) {
                draft.format = type
            } else if formats.contains(storedFormat) {
                draft.format = storedFormat
            }
            draft.seats = store.seatLimits(for: draft.format).upperBound
        }
        .onChange(of: draft.format) { _, format in
            let limits = store.seatLimits(for: format)
            draft.seats = FormatRules.isCommander(format) ? limits.upperBound : limits.lowerBound
        }
        .onChange(of: draft.seats) { _, seats in draft.computers = min(draft.computers, seats - 1) }
    }

    private var formats: [String] {
        let pinned = store.pinnedFormats
        return pinned + store.deckTypes.filter { !pinned.contains($0) }
    }

    private func create() {
        storedFormat = draft.format
        router.open(draft)
    }
}
