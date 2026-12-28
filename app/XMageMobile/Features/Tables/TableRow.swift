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
        table.bestOf > 1 ? "\(table.format) · Best of \(table.bestOf)" : table.format
    }
}
