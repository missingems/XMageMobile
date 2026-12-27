import SwiftUI

struct DeckBoxArt: View {
    let name: String
    var colors: [String] = []
    var cover: DeckLine?
    var width: CGFloat = 120
    var isRandom = false

    @State private var image: UIImage?

    private var height: CGFloat { width * 1.3 }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: width * 0.09)
        ZStack {
            shape
                .fill(LinearGradient(colors: tones, startPoint: .topLeading, endPoint: .bottomTrailing))
            VStack(spacing: 0) {
                ZStack {
                    Rectangle().fill(Theme.ink)
                    if let image {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                    } else {
                        EmblemArt(emblem: Emblem.named(isRandom ? "surprise" : name))
                    }
                    if isRandom {
                        Text("?")
                            .font(.display(width * 0.5))
                            .foregroundStyle(Theme.parchment)
                            .shadow(color: .black, radius: 4, y: 3)
                    }
                }
                .frame(width: width * 0.82, height: height * 0.66)
                .clipShape(.rect(cornerRadius: width * 0.05))
                .overlay { RoundedRectangle(cornerRadius: width * 0.05).strokeBorder(Theme.brassRim, lineWidth: max(1.5, width * 0.022)) }
                .padding(.top, width * 0.09)
                Spacer(minLength: 0)
                HStack(spacing: width * 0.03) {
                    if colors.isEmpty {
                        ManaGem(token: "C", size: max(13, width * 0.14))
                    } else {
                        ForEach(colors, id: \.self) { ManaGem(token: $0, size: max(13, width * 0.14)) }
                    }
                }
                Spacer(minLength: 0)
            }
        }
        .frame(width: width, height: height)
        .overlay { shape.strokeBorder(Theme.brassRim, lineWidth: max(2, width * 0.025)) }
        .overlay(alignment: .top) {
            Capsule()
                .fill(Theme.brassRim)
                .frame(width: width * 0.3, height: max(4, width * 0.06))
                .offset(y: -width * 0.02)
        }
        .task(id: cover?.id) {
            image = nil
            guard let cover else { return }
            image = await CardImageLoader.shared.image(set: cover.set, number: cover.number, name: cover.frontName, variant: .artCrop)
        }
        .accessibilityHidden(true)
    }

    private var tones: [Color] {
        let picked = colors.compactMap(ManaColor.init(rawValue:))
        guard let first = picked.first else { return [Theme.walnutLight, Theme.walnutDark] }
        let second = picked.count > 1 ? picked[1] : first
        return [first.dark, second.dark.mix(with: .black, by: 0.35)]
    }
}
