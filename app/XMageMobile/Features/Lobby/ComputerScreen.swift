import SwiftUI

struct ComputerScreen: View {
    @Environment(GameStore.self) private var store
    @Environment(ShellRouter.self) private var router
    @AppStorage("deck") private var deck = PlayerProfile.defaultDeck
    @AppStorage("opponentDeck") private var firstRival = ""
    @AppStorage("opponentDeck2") private var secondRival = ""
    @AppStorage("opponentDeck3") private var thirdRival = ""
    @AppStorage("rivals") private var rivals = 1
    @AppStorage("computerCommander") private var commanderDuel = false
    private var usesCommander: Bool { rivals > 1 || commanderDuel }

    var body: some View {
        ZStack {
            RoomBackdrop(dim: 0.1, showsTable: true)
            VStack(spacing: 6) {
                ScreenHeader(title: "Play the Computer", onBack: router.back) {
                    StatusCharm()
                }
                HStack(spacing: 16) {
                    TiltingDeckBox(id: deck, width: 118) { router.go(.decks(.mine)) }
                        .frame(maxWidth: .infinity)
                    setup
                        .frame(maxWidth: 420)
                }
                .frame(maxHeight: .infinity)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
    }

    private var setup: some View {
        TitledPanel(title: "Your Rivals") {
            VStack(spacing: 10) {
                BrassSegments(options: [1, 2, 3], selection: $rivals, size: 17) { $0 == 1 ? "1 rival" : "\($0) rivals" }
                if rivals == 1 {
                    BrassSegments(options: [false, true], selection: $commanderDuel, size: 15) { $0 ? "Commander" : "1v1 Duel" }
                } else {
                    Text("Commander, everyone for themselves")
                        .font(.body(14, weight: .bold))
                        .foregroundStyle(Theme.brassLight)
                        .frame(height: 46)
                }
                HStack(spacing: 10) {
                    ForEach(0..<rivals, id: \.self) { index in
                        rival(index)
                    }
                }
                .frame(height: 92)
                Button(action: start) {
                    Label(startTitle, systemImage: "flag.2.crossed.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.game(.primary, size: 21))
                .disabled(store.phase != .lobby)
            }
        }
    }

    private var startTitle: String {
        switch store.phase {
        case .startingGame: "Shuffling…"
        case .lobby: "Start the Match"
        case .failed: "No Connection"
        default: "Waking the Engine…"
        }
    }

    private func rival(_ index: Int) -> some View {
        let id = [firstRival, secondRival, thirdRival][index]
        return Button {
            router.go(.decks(.opponent(index)))
        } label: {
            VStack(spacing: 3) {
                Medallion(emblem: Emblem.all[[7, 9, 19][index]], diameter: 46)
                Text(DeckShelf.shared.title(id))
                    .font(.body(13, weight: .bold))
                    .foregroundStyle(Theme.parchment)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity)
            }
            .padding(6)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.ink.opacity(0.55), in: .rect(cornerRadius: 14))
            .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(Theme.brassDark, lineWidth: 1.5) }
        }
        .buttonStyle(.press)
        .accessibilityLabel("Rival \(index + 1) deck: \(DeckShelf.shared.title(id))")
    }

    private func start() {
        let picks = Array([firstRival, secondRival, thirdRival].prefix(rivals)).filter { !$0.isEmpty && !$0.hasPrefix(DeckSummary.importedPrefix) }
        let type = rivals > 1 ? store.commanderType : usesCommander ? store.commanderDuelType : store.duelType
        store.startGame(ComputerGameSetup(deck: DeckShelf.shared.choice(deck), gameType: type, opponents: rivals,
                                          opponentDecks: picks))
    }
}
