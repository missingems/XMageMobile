import SwiftUI

struct RankingColumn: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        let mine = store.username ?? PlayerProfile.name
        List {
            Section {
                ForEach(Array(store.ratedPlayers.enumerated()), id: \.element) { index, player in
                    HStack(spacing: 16) {
                        Text(index + 1, format: .number)
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 24, alignment: .leading)
                        Text(player.name == mine ? "You" : player.name)
                            .fontWeight(player.name == mine ? .semibold : .regular)
                            .lineLimit(1)
                        Spacer()
                        Text(player.rating, format: .number).monospacedDigit().foregroundStyle(.secondary)
                    }
                    .frame(minHeight: 40)
                }
            } header: {
                ColumnHeader("Ranking · Online Now")
            }
        }
        .listStyle(.sidebar)
        .overlay {
            if store.ratedPlayers.isEmpty { ContentUnavailableView("No Rated Players Online", systemImage: "list.number") }
        }
        .columnTitle("Ranking · Online Now")
    }
}
