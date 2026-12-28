import SwiftUI

struct AboutSettings: View {
    private let credits = [
        ("XMage", "The rules engine behind every game. MIT licence, © the XMage contributors."),
        ("Volkhov", "Typeface by Cyreal. SIL Open Font License."),
        ("Tabletop Sans", "Based on an open typeface by Adobe. SIL Open Font License."),
        ("Scryfall", "Card images and card data, loaded while you use the app."),
        ("Fan Project", "Unofficial fan project, not affiliated with or endorsed by Wizards of the Coast. Magic: The Gathering and card art belong to their owners.")
    ]

    var body: some View {
        Section {
            ForEach(credits, id: \.0) { credit in
                VStack(alignment: .leading, spacing: 2) {
                    Text(credit.0)
                    Text(credit.1).font(.subheadline).foregroundStyle(.secondary)
                }
            }
        } header: {
            ColumnHeader("About")
        }
    }
}
