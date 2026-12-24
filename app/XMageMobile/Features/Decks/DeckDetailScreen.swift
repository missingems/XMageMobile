import SwiftUI

struct DeckDetailScreen: View {
    let id: String

    @Environment(ShellRouter.self) private var router
    @AppStorage("deck") private var deck = PlayerProfile.defaultDeck
    @State private var profile: DeckProfile?
    @State private var zoomed: DeckLine?

    private var shelf: DeckShelf { .shared }

    var body: some View {
        ZStack {
            RoomBackdrop(dim: 0.35)
            VStack(spacing: 6) {
                ScreenHeader(title: shelf.title(id), onBack: router.back) {
                    actions
                }
                if let list = shelf.list(id) {
                    HStack(alignment: .top, spacing: 10) {
                        wall(list)
                        summary(list)
                            .frame(width: 214)
                    }
                } else {
                    Spacer()
                    Text("This deck can’t be read.")
                        .font(.display(20))
                        .foregroundStyle(Theme.parchment)
                    Spacer()
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 8)
            if let zoomed {
                CardZoom(card: zoomed.deckCard) { self.zoomed = nil }
            }
        }
        .deckProfile(id, into: $profile)
    }

    @ViewBuilder
    private var actions: some View {
        if shelf.summary(id)?.isImported == true {
            Button {
                router.show(.renameDeck(id))
            } label: {
                Image(systemName: "pencil")
            }
            .buttonStyle(.round(44))
            .accessibilityLabel("Rename")
            Button {
                router.show(.deleteDeck(id))
            } label: {
                Image(systemName: "trash.fill")
            }
            .buttonStyle(.round(44))
            .accessibilityLabel("Delete")
        }
        Button(deck == id ? "In Hand ✓" : "Play This") {
            deck = id
            SoundBox.shared.play(.shuffle)
            Haptics.success()
        }
        .buttonStyle(.game(.primary, size: 16))
        .disabled(deck == id)
    }

    private func wall(_ list: DeckList) -> some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 10) {
                ForEach(DeckGroup.groups(list, facts: profile?.facts ?? [:])) { group in
                    Text("\(group.title) · \(group.count)")
                        .font(.display(17))
                        .foregroundStyle(Theme.brassLight)
                        .shadow(color: .black, radius: 0, y: 1.5)
                        .accessibilityAddTraits(.isHeader)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 92, maximum: 108), spacing: 10)], alignment: .leading, spacing: 10) {
                        ForEach(group.lines) { line in
                            DeckCardCell(line: line, width: 92) {
                                SoundBox.shared.play(.cardPick)
                                zoomed = line
                            }
                        }
                    }
                }
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 4)
        }
        .scrollIndicators(.hidden)
    }

    private func summary(_ list: DeckList) -> some View {
        FittingScroll {
            VStack(spacing: 10) {
                HStack {
                    Text("\(list.count) cards")
                        .font(.display(18))
                    Spacer()
                    ForEach(profile?.colors ?? [], id: \.self) { ManaGem(token: $0, size: 20) }
                }
                if list.needsCommander {
                    Button("Choose Commander") { router.show(.chooseCommander(id)) }
                        .buttonStyle(.game(.secondary, size: 15))
                }
                if let profile {
                    ManaCurveView(curve: profile.curve)
                    ColorBreakdown(pips: profile.pips)
                }
                if !list.problems.isEmpty {
                    Text("\(list.problems.count) lines couldn’t be read.")
                        .font(.body(13, weight: .bold))
                        .foregroundStyle(Theme.rose)
                }
            }
            .padding(14)
        }
        .background { PanelSurface(surface: .wood, radius: 18, seed: 13) }
        .foregroundStyle(Theme.parchment)
        .padding(.bottom, 8)
        .fixedSize(horizontal: false, vertical: false)
    }
}
