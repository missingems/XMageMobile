import SwiftUI

struct TableRow: View {
    let table: OnlineTable

    var body: some View {
        ColumnRow {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(table.title).lineLimit(1)
                    HStack(spacing: 4) {
                        if table.passworded {
                            Image(systemName: "lock.fill").imageScale(.small).accessibilityLabel("Needs a password")
                        }
                        if table.rated {
                            Label("Ranked", systemImage: "trophy.fill")
                                .labelStyle(.titleAndIcon)
                                .imageScale(.small)
                                .foregroundStyle(.tint)
                                .layoutPriority(1)
                            Text("·")
                        }
                        Text(detail).lineLimit(1)
                    }
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                }
                Spacer()
                Seats(taken: table.seats.count { !$0.isOpen }, total: table.seats.count)
            }
        }
    }

    private var detail: String {
        var parts: [String] = []
        if let minutes = table.minutes { parts.append("\(minutes) min") }
        if table.bestOf > 1 { parts.append("Best of \(table.bestOf)") }
        parts.append(table.format)
        return parts.joined(separator: " · ")
    }
}
