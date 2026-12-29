import SwiftUI

struct PortalLandTile: View, Equatable {
    let art: PortalArt
    let width: CGFloat

    @Environment(\.displayScale) private var displayScale
    @State private var image: UIImage?

    static func == (a: PortalLandTile, b: PortalLandTile) -> Bool {
        a.art == b.art && a.width == b.width
    }

    var body: some View {
        let full = width / 0.846
        let pixels = PortalPictures.bucket(full, scale: displayScale)
        let shape = RoundedRectangle(cornerRadius: width * 0.09, style: .continuous)
        Group {
            if let image = image ?? PortalPictures.cached(art, pixels: pixels) {
                Image(uiImage: image).resizable()
                    .frame(width: full, height: full * PortalStyle.cardRatio)
                    .offset(y: full * PortalStyle.cardRatio * 0.165)
            } else {
                CardFrameStyle.gradient(for: art.card)
            }
        }
        .frame(width: width, height: width * 0.72)
        .clipShape(shape)
        .overlay { shape.stroke(.black, lineWidth: width * 0.06) }
        .background { shape.fill(.black).shadow(color: .black.opacity(0.45), radius: 3, y: 2) }
        .task(id: "\(art.key)|\(Int(pixels))") {
            guard let loaded = await CardImageLoader.shared.thumbnail(set: art.set, number: art.number, name: art.name,
                                                                      faceDown: art.faceDown, pixelWidth: pixels) else { return }
            PortalPictures.store(loaded, art, pixels: pixels)
            image = loaded
        }
    }
}
