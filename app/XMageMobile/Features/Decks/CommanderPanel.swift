import SwiftUI

struct CommanderPanel: View {
    let id: String

    @Environment(ShellRouter.self) private var router
    @State private var profile: DeckProfile?

    var body: some View {
        let list = DeckShelf.shared.list(id)
        let leaders = (list?.lines ?? []).filter { profile?.facts[$0.frontName]?.canLead == true }
        TitledPanel(title: "Who Leads?", onClose: router.dismiss, closeLabel: "Decide later") {
            VStack(spacing: 10) {
                Text("Tap the card that commands this deck.")
                    .font(.body(15, weight: .semibold))
                if leaders.isEmpty {
                    Text(profile?.facts.isEmpty == false ? "No legendary creature found in this list." : "Reading the cards…")
                        .font(.body(14))
                        .frame(height: 150)
                } else {
                    ScrollView(.horizontal) {
                        HStack(spacing: 12) {
                            ForEach(leaders) { line in
                                DeckCardCell(line: line, width: 120) { choose(line.name) }
                            }
                        }
                        .padding(8)
                    }
                    .scrollIndicators(.hidden)
                }
            }
        }
        .frame(maxWidth: 600)
        .deckProfile(id, into: $profile)
    }

    private func choose(_ name: String) {
        guard var list = DeckShelf.shared.list(id) else { return }
        list.makeCommander(name)
        DeckShelf.shared.save(list, replacing: id)
        SoundBox.shared.play(.creatureLand)
        router.dismiss()
        router.go(.deck(id))
    }
}
