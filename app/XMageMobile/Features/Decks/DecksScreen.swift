import SwiftUI

struct DecksScreen: View {
    let role: DeckRole?

    @Environment(ShellRouter.self) private var router
    @AppStorage("deck") private var deck = PlayerProfile.defaultDeck
    @AppStorage("opponentDeck") private var firstRival = ""
    @AppStorage("opponentDeck2") private var secondRival = ""
    @AppStorage("opponentDeck3") private var thirdRival = ""
    @AppStorage("deckFolder") private var storedFolder = DeckSummary.mine
    @State private var query = ""

    private var shelf: DeckShelf { .shared }

    private var selected: String {
        switch role {
        case nil, .mine: deck
        case let .opponent(index): [firstRival, secondRival, thirdRival][index]
        }
    }

    private var folders: [String] {
        if case .opponent = role { return shelf.folders.filter { $0 != DeckSummary.imported } }
        return shelf.folders
    }

    private var folder: String { folders.contains(storedFolder) ? storedFolder : folders.first ?? "" }

    private var decks: [DeckSummary] {
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        if trimmed.isEmpty { return shelf.all.filter { $0.folder == folder } }
        return Array(shelf.all.filter { $0.name.localizedStandardContains(trimmed) && folders.contains($0.folder) }.prefix(120))
    }

    var body: some View {
        ZStack {
            RoomBackdrop(dim: 0.3)
            VStack(spacing: 8) {
                ScreenHeader(title: role?.title ?? "Deck Shelf", onBack: router.back) {
                    ParchmentField(prompt: "Search", text: $query, symbol: "magnifyingglass")
                        .frame(width: 150)
                    if role == nil || role == .mine {
                        Button {
                            router.show(.importDeck)
                        } label: {
                            Image(systemName: "square.and.arrow.down.fill")
                        }
                        .buttonStyle(.round(46))
                        .accessibilityLabel("Import a deck")
                    }
                }
                HStack(spacing: 10) {
                    tabs
                    shelves
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 8)
        }
    }

    private var tabs: some View {
        ScrollView {
            VStack(spacing: 6) {
                ForEach(folders, id: \.self) { name in
                    FolderTab(title: name, count: shelf.all.count { $0.folder == name }, isSelected: query.isEmpty && name == folder) {
                        query = ""
                        storedFolder = name
                        Haptics.tick()
                    }
                }
            }
            .padding(.bottom, 12)
        }
        .scrollIndicators(.hidden)
        .frame(width: 150)
    }

    private var shelves: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 126), spacing: 8)], spacing: 14) {
                if role != nil, query.isEmpty {
                    RandomDeckTile(width: 100, isSelected: selected.isEmpty) { pick("") }
                }
                ForEach(decks) { item in
                    DeckTile(deck: item, width: 100, isSelected: item.id == selected) {
                        if let role, role != .mine {
                            pick(item.id)
                        } else {
                            router.go(.deck(item.id))
                        }
                    }
                }
            }
            .padding(.top, 10)
            .padding(.bottom, 16)
            if decks.isEmpty {
                Text(query.isEmpty ? "This shelf is empty. Import a deck to fill it." : "No deck by that name.")
                    .font(.body(15, weight: .semibold))
                    .foregroundStyle(Theme.parchment.opacity(0.8))
                    .padding(.top, 30)
            }
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .id(folder)
    }

    private func pick(_ id: String) {
        SoundBox.shared.play(.cardPick)
        Haptics.success()
        switch role {
        case nil, .mine: deck = id
        case .opponent(0): firstRival = id
        case .opponent(1): secondRival = id
        case .opponent: thirdRival = id
        }
        router.back()
    }
}
