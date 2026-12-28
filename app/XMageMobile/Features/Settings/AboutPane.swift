import SwiftUI

struct AboutPane: View {
    private let credits = [
        ("XMage", "The rules engine behind every game. MIT licence, © the XMage contributors."),
        ("Volkhov", "Typeface by Cyreal. SIL Open Font License."),
        ("Tabletop Sans", "Based on an open typeface by Adobe. SIL Open Font License."),
        ("Scryfall", "Card images and card data come from Scryfall while you play."),
        ("Fan project", "Unofficial fan project, not affiliated with or endorsed by Wizards of the Coast. Magic: The Gathering and card art belong to their owners.")
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(credits, id: \.0) { entry in
                VStack(alignment: .leading, spacing: 1) {
                    Text(entry.0)
                        .font(.display(17))
                        .foregroundStyle(Theme.gold)
                    Text(entry.1)
                        .font(.body(14))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}
