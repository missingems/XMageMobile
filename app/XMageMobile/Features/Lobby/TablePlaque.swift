import SwiftUI

struct TablePlaque: View {
    let table: OnlineTable
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                SeatRing(seats: table.seats, diameter: 80)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 5) {
                        if table.passworded {
                            Image(systemName: "lock.fill")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(Theme.brassLight)
                                .accessibilityLabel("Needs a password")
                        }
                        Text(table.title)
                            .font(.display(17))
                            .lineLimit(1)
                    }
                    Text(kind)
                        .font(.body(13, weight: .bold))
                        .foregroundStyle(Theme.brassLight)
                        .lineLimit(1)
                    Text(table.format)
                        .font(.body(13))
                        .lineLimit(1)
                    Text(detail)
                        .font(.body(13))
                        .opacity(0.75)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 10)
            .frame(height: 108)
            .background { PanelSurface(surface: .wood, radius: 18, seed: seed) }
            .foregroundStyle(Theme.parchment)
            .opacity(table.freeSeats > 0 ? 1 : 0.55)
            .contentShape(.rect)
        }
        .buttonStyle(.press)
        .disabled(table.freeSeats == 0)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Sits down at this table")
    }

    private var seed: UInt64 {
        var random = SeededRandom(table.id)
        return random.next() % 500
    }

    private var kind: String {
        let players = table.seats.count
        if table.isCommander { return players > 2 ? "Commander · \(players) players" : "Commander duel" }
        return players > 2 ? "\(players) players" : "1v1"
    }

    private var detail: String {
        var parts: [String] = []
        if table.bestOf > 1 { parts.append("Best of \(table.bestOf)") }
        if table.rated { parts.append("Ranked") }
        if table.freeSeats == 0 { parts.append("Full") }
        if let created = table.createdDate {
            let minutes = max(0, Int(-created.timeIntervalSinceNow / 60))
            parts.append(minutes < 1 ? "just now" : minutes < 60 ? "\(minutes) min" : "\(minutes / 60) h")
        }
        return parts.joined(separator: " · ")
    }
}
