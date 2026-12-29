import SwiftUI

struct PlayersColumn: View {
    @Environment(GameStore.self) private var store
    @Environment(BrowserRouter.self) private var router
    @Environment(\.horizontalSizeClass) private var size
    @State private var asksPassword = false
    @State private var asksToMove = false
    @State private var password = ""
    @State private var isPreparing = false

    private var table: OnlineTable? { router.current(in: store) }
    private var isSeated: Bool { router.tableID != nil && router.tableID == store.waitingTable?.id }

    var body: some View {
        @Bindable var router = router
        List(selection: $router.openChat) {
            if let table {
                Section {
                    ForEach(Array(names(table).enumerated()), id: \.offset) { _, name in
                        PlayerRow(name: name, isReady: name != "You" || isSeated)
                    }
                    ForEach(0..<openSeats(table), id: \.self) { _ in
                        Text("Open Seat").foregroundStyle(.tertiary).frame(minHeight: 40)
                    }
                } header: {
                    ColumnHeader("Players")
                }
            }
            if isSeated {
                Section {
                    ColumnRow {
                        Label("Table Chat", systemImage: "bubble.left.and.bubble.right")
                            .badge(ChatReads.shared.unread(store.tableChat, in: .table))
                    }
                    .tag(ChatChannel.table)
                    Button(store.isTableOwner ? "Close Table" : "Leave Table", systemImage: "rectangle.portrait.and.arrow.right",
                           role: .destructive, action: store.leaveTable)
                        .tint(.red)
                        .disabled(store.isReconnecting)
                }
            } else if router.tableID == TableDraft.id {
                Section {
                    Button("Discard Table", systemImage: "trash", role: .destructive) {
                        router.tableID = nil
                        router.draft = nil
                    }
                    .tint(.red)
                }
            }
        }
        .listStyle(.sidebar)
        .columnTitle("Players")
        .task(id: router.deckID) {
            if let deck = router.deckID, let table { await DeckChecker.shared.check(deck, in: table.deckType) }
        }
        .safeAreaInset(edge: .bottom) {
            if size == .regular { action.controlSize(.large).padding(.horizontal, 10).padding(.bottom, 16) }
        }
        .toolbar {
            if size != .regular { ToolbarItem(placement: .confirmationAction) { action } }
        }
        .alert("Table Password", isPresented: $asksPassword) {
            SecureField("Password", text: $password)
            Button("Cancel", role: .cancel) {}
            Button("Ready", action: sit)
        }
        .confirmationDialog("Leave your other table?", isPresented: $asksToMove, titleVisibility: .visible) {
            Button("Leave and Join", role: .destructive, action: join)
        }
    }

    private var action: some View {
        Button {
            isSeated ? store.startTable() : ready()
        } label: {
            Text(title).frame(maxWidth: size == .regular ? .infinity : nil)
        }
        .buttonStyle(.glassProminent)
        .disabled(!isEnabled)
        .keyboardShortcut(.defaultAction)
    }

    private var title: String {
        if isSeated {
            if store.isStartingTable { return "Starting" }
            return store.isTableOwner && table?.isReadyToStart == true ? "Play" : "Waiting"
        }
        if store.isSeating || isPreparing { return "Joining" }
        return router.live(in: store) == nil ? "Table Closed" : "Ready"
    }

    private var isEnabled: Bool {
        guard !store.isReconnecting, !isPreparing else { return false }
        if isSeated { return store.isTableOwner && table?.isReadyToStart == true && !store.isStartingTable }
        guard store.phase == .lobby, !store.isSeating, let table = router.live(in: store), let deck = router.deckID else { return false }
        return table.freeSeats > 0 && DeckChecker.shared.isPlayable(deck, in: table.deckType)
    }

    private func names(_ table: OnlineTable) -> [String] {
        let mine = store.username ?? PlayerProfile.name
        let seated = table.seats.filter { !$0.isOpen }.map { isSeated && $0.name == mine ? "You" : $0.name }
        return isSeated || table.freeSeats == 0 ? seated : seated + ["You"]
    }

    private func openSeats(_ table: OnlineTable) -> Int {
        table.seats.count - names(table).count
    }

    private func ready() {
        if store.waitingTable != nil { asksToMove = true } else { join() }
    }

    private func join() {
        if router.tableID != TableDraft.id, table?.passworded == true {
            password = ""
            asksPassword = true
        } else {
            sit()
        }
    }

    private func sit() {
        guard let table, let deck = router.deckID else { return }
        let choice = DeckShelf.shared.choice(deck)
        if table.id == TableDraft.id, let draft = router.draft {
            isPreparing = true
            Task {
                let rivals = await DeckChecker.shared.computerDecks(draft.computers, format: draft.format)
                isPreparing = false
                guard router.tableID == TableDraft.id, router.draft == draft, router.deckID == deck, store.phase == .lobby else { return }
                store.createTable(TableSetup(deck: choice, gameType: store.gameType(for: draft.format, seats: draft.seats),
                                             deckType: draft.format, name: table.title, password: draft.password.isEmpty ? nil : draft.password,
                                             seats: draft.seats, computers: draft.computers, computerDecks: rivals, bestOf: draft.bestOf,
                                             rated: draft.countsForRanking, minutes: draft.minutes))
            }
        } else {
            store.joinTable(table, deck: choice, password: table.passworded ? password : nil)
        }
    }
}
