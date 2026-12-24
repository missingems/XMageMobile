import SwiftUI

struct WaitingRoom: View {
    let table: OnlineTable

    @Environment(GameStore.self) private var store

    var body: some View {
        HStack(spacing: 14) {
            VStack(spacing: 6) {
                Ribbon(title: table.title, size: 20)
                Text("\(table.format)\(table.bestOf > 1 ? " · Best of \(table.bestOf)" : "")")
                    .font(.body(14, weight: .bold))
                    .foregroundStyle(Theme.brassLight)
                    .lineLimit(1)
                GeometryReader { proxy in
                    SeatRing(seats: table.seats, diameter: min(proxy.size.width, proxy.size.height), showsNames: true)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                HStack(spacing: 8) {
                    Image(systemName: "hourglass")
                        .symbolEffect(.rotate)
                    Text(table.isReadyToStart ? "Shuffling up…" : waiting)
                }
                .font(.display(17))
                .foregroundStyle(Theme.parchment)
                Button(store.isTableOwner ? "Close Table" : "Leave Table", action: store.leaveTable)
                    .buttonStyle(.game(.danger, size: 16))
            }
            .frame(maxWidth: .infinity)
            VStack(spacing: 8) {
                Ribbon(title: "Table Talk", size: 16)
                ChatPanel(channel: .table)
            }
            .padding(12)
            .frame(width: 310)
            .background { PanelSurface(surface: .wood, seed: 9) }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
    }

    private var waiting: String {
        let free = table.seats.filter(\.isOpen).count
        return free == 1 ? "Waiting for one more player" : free == 0 ? "Everyone’s here" : "Waiting for \(free) more players"
    }
}
