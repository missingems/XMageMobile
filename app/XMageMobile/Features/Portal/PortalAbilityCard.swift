import SwiftUI

struct PortalAbilityCard: View {
    let art: PortalArt
    let ability: PortalAbility
    let mine: Bool
    let width: CGFloat

    @State private var picture: UIImage?

    var body: some View {
        let glow = mine ? PortalStyle.accent : PortalStyle.danger
        VStack(spacing: 0) {
            Color(white: 0.12)
                .overlay {
                    if let picture {
                        Image(uiImage: picture).resizable().scaledToFill()
                    }
                }
                .frame(width: width, height: width * 0.62)
                .clipped()
                .overlay(alignment: .bottom) { glow.frame(height: max(width * 0.014, 1.5)) }
            VStack(spacing: width * 0.035) {
                Text(ability.name)
                    .font(PortalStyle.font(width * 0.1))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                RuleText(ability.rule, size: width * 0.082)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.6)
                    .frame(maxHeight: .infinity)
            }
            .foregroundStyle(.white)
            .padding(width * 0.055)
        }
        .frame(width: width, height: width * PortalStyle.cardRatio)
        .background(LinearGradient(colors: [Color(red: 0.16, green: 0.18, blue: 0.24), Color(red: 0.07, green: 0.08, blue: 0.11)],
                                   startPoint: .top, endPoint: .bottom))
        .clipShape(.rect(cornerRadius: width * 0.055, style: .continuous))
        .task(id: art.key) {
            guard !art.faceDown else { return }
            picture = await CardImageLoader.shared.image(set: art.set, number: art.number, name: art.name, variant: .artCrop)
        }
    }
}
