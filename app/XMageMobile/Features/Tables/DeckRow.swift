import SwiftUI

struct DeckRow: View {
    let deck: DeckSummary
    let format: String
    let verdict: DeckVerdict?

    var body: some View {
        ColumnRow {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(deck.name).lineLimit(1)
                    Text(verdict?.problem ?? OnlineTable.formatName(format))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                .opacity(verdict?.problem == nil ? 1 : 0.5)
                Spacer()
                status.font(.subheadline)
            }
        }
    }

    @ViewBuilder
    private var status: some View {
        switch verdict {
        case .legal: Text("Legal").foregroundStyle(.green)
        case .illegal: Text("Not Legal").foregroundStyle(.red)
        case .unknown: Text("Not Checked").foregroundStyle(.secondary)
        case nil: ProgressView()
        }
    }
}
