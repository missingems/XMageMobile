import SwiftUI

struct OnlineScreen: View {
    @Environment(GameStore.self) private var store
    @Environment(ShellRouter.self) private var router
    @AppStorage("deck") private var deck = PlayerProfile.defaultDeck
    @AppStorage("serverHost") private var serverHost = "xmage.today"
    @State private var filter = TableFilter.all

    var body: some View {
        ZStack {
            RoomBackdrop(dim: 0.15)
            if let table = store.waitingTable {
                WaitingRoom(table: table)
                    .transition(.scale(scale: 0.94).combined(with: .opacity))
            } else {
                browser
            }
        }
        .animation(.spring(duration: 0.4, bounce: 0.2), value: store.waitingTable?.id)
    }

    private var browser: some View {
        VStack(spacing: 8) {
            ScreenHeader(title: "Open Tables", onBack: router.back) {
                StatusCharm()
                ChatButton()
            }
            BrassSegments(options: TableFilter.allCases, selection: $filter) { $0.rawValue }
                .frame(maxWidth: 440)
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            footer
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 4)
    }

    @ViewBuilder
    private var content: some View {
        let tables = store.tables.filter(filter.includes).sorted { $0.freeSeats > 0 && $1.freeSeats == 0 }
        if !store.phase.isConnected {
            empty(ConnectionStatus(store).title, detail: ConnectionStatus(store).detail, symbol: "antenna.radiowaves.left.and.right")
        } else if !store.hasLoadedTables {
            empty("Looking around the room", detail: "Asking \(serverHost) who’s playing…", symbol: "hourglass")
        } else if tables.isEmpty {
            empty("No tables here yet", detail: "Light the candle yourself: host one and friends can sit down.", symbol: "flame.fill")
        } else {
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 262), spacing: 10)], spacing: 12) {
                    ForEach(tables) { table in
                        TablePlaque(table: table) { join(table) }
                    }
                }
                .padding(.vertical, 6)
                .padding(.horizontal, 2)
            }
            .scrollIndicators(.hidden)
        }
    }

    private func empty(_ title: String, detail: String, symbol: String) -> some View {
        VStack(spacing: 8) {
            Image(systemName: symbol)
                .font(.system(size: 36, weight: .bold))
                .foregroundStyle(Theme.ember)
                .symbolEffect(.pulse)
            Text(title)
                .font(.display(22))
            Text(detail)
                .font(.body(15))
                .opacity(0.8)
                .multilineTextAlignment(.center)
                .lineLimit(3)
        }
        .foregroundStyle(Theme.parchment)
        .frame(maxWidth: 420)
    }

    private var footer: some View {
        HStack(spacing: 10) {
            DeckChip(id: deck) { router.go(.decks(.mine)) }
                .frame(maxWidth: 230, alignment: .leading)
            Spacer(minLength: 0)
            Button {
                router.show(.createTable)
            } label: {
                Text("New Table")
            }
            .buttonStyle(.game(.secondary, size: 17))
            .disabled(store.phase != .lobby || store.isSeating)
            Button(action: hostCommander) {
                Label(store.isSeating ? "Setting Up…" : "Host Commander", systemImage: "crown.fill")
            }
            .buttonStyle(.game(.primary, size: 18))
            .disabled(store.phase != .lobby || store.isSeating)
        }
    }

    private func hostCommander() {
        askForAlerts()
        store.createTable(TableSetup(deck: DeckShelf.shared.choice(deck), gameType: store.commanderType,
                                     deckType: store.defaultFormat(commander: true), seats: 4))
    }

    private func join(_ table: OnlineTable) {
        if table.passworded {
            router.show(.password(table))
        } else {
            askForAlerts()
            store.joinTable(table, deck: DeckShelf.shared.choice(deck), password: nil)
        }
    }

    private func askForAlerts() {
        if TurnAlerts.shared.shouldPrime {
            router.show(.notificationPrimer)
        }
    }
}
