import SwiftUI

struct DeckCardImage: View {
    let card: DeckCard
    let width: Double

    @State private var image: UIImage?

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: width * 0.05, style: .continuous)
        Group {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    shape.fill(LinearGradient(colors: [Color(white: 0.22), Color(white: 0.12)], startPoint: .top, endPoint: .bottom))
                    shape.strokeBorder(.white.opacity(0.12), lineWidth: 1)
                    Text(card.name)
                        .font(PortalStyle.font(max(9, width * 0.12), strong: false))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .padding(width * 0.07)
                }
            }
        }
        .frame(width: width, height: width * 1.396)
        .clipShape(shape)
        .accessibilityHidden(true)
        .task(id: card.id) {
            image = await CardImageLoader.shared.image(set: card.set, number: card.number, name: card.name)
        }
    }
}
