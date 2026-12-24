import SwiftUI

struct InspectCard: View {
    let card: Card
    let height: CGFloat
    let actionTitle: String?
    let action: () -> Void

    var body: some View {
        let cardHeight = min(height - 40, 430)
        let width = cardHeight * CardFrameStyle.aspectRatio
        HStack(alignment: .center, spacing: 12) {
            CardArt(card: card, width: width)
                .shadow(color: .black.opacity(0.7), radius: 18, y: 8)
                .accessibilityLabel(card.name)
            GamePanel(surface: .parchment) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(card.name)
                            .font(.custom("Planewalker-Bold", fixedSize: 19))
                        Spacer(minLength: 4)
                        ManaCostView(cost: card.manaCost, size: 16)
                    }
                    if let typeLine = card.typeLine, !typeLine.isEmpty {
                        Text(typeLine)
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .opacity(0.75)
                    }
                    ScrollView {
                        VStack(alignment: .leading, spacing: 6) {
                            ForEach(Array(card.rules.enumerated()), id: \.offset) { _, rule in
                                Text(rule.replacing(/<[^>]+>/, with: ""))
                                    .font(.system(size: 13, design: .rounded))
                            }
                            ForEach(card.counters, id: \.name) { counter in
                                Text("\(counter.count) × \(counter.name) counter")
                                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                            }
                            if let damage = card.damage, damage > 0 {
                                Text("\(damage) damage")
                                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                                    .foregroundStyle(Theme.rose)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .scrollBounceBehavior(.basedOnSize)
                    if card.showsPowerToughness, let power = card.power, let toughness = card.toughness {
                        Text("\(power)/\(toughness)").font(.display(20)).frame(maxWidth: .infinity, alignment: .trailing)
                    } else if let loyalty = card.loyalty {
                        Text("Loyalty \(loyalty)").font(.display(16)).frame(maxWidth: .infinity, alignment: .trailing)
                    }
                    if let actionTitle {
                        Button(actionTitle, action: action)
                            .buttonStyle(.game(.primary, size: 15))
                            .frame(maxWidth: .infinity)
                    }
                }
            }
            .frame(width: 210, height: cardHeight)
        }
    }
}
