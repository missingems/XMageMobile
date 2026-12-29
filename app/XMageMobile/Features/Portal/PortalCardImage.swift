import SwiftUI

struct PortalCardImage: View {
    let art: PortalArt
    let width: CGFloat
    var showsArtist = false

    @Environment(\.displayScale) private var displayScale
    @State private var loaded: (key: String, image: UIImage)?
    @State private var artist: (key: String, name: String)?

    var body: some View {
        let pixels = PortalPictures.bucket(width, scale: displayScale)
        let height = width * PortalStyle.cardRatio
        let foot = showsArtist && !art.faceDown ? max(width * 0.115, 10) : 0
        let image = loaded?.key == art.key ? loaded?.image : PortalPictures.cached(art, pixels: pixels)
        let credit = artist?.key == art.key ? artist?.name : PortalPictures.artist(art)
        VStack(spacing: 0) {
            Group {
                if let image {
                    Image(uiImage: image).resizable().interpolation(.high)
                } else if art.faceDown {
                    Color(red: 0.24, green: 0.17, blue: 0.11)
                } else {
                    CardFace(card: art.card, width: width)
                }
            }
            .frame(width: width, height: height)
            .frame(width: width, height: image == nil ? height : height - (credit == nil ? 0 : foot), alignment: .top)
            .clipped()
            if image != nil, let credit, foot > 0 {
                HStack(spacing: width * 0.02) {
                    Image(systemName: "paintbrush.pointed.fill").font(.system(size: max(width * 0.042, 4.5)))
                    Text(credit).font(PortalStyle.font(max(width * 0.07, 6.5), strong: false)).lineLimit(1).minimumScaleFactor(0.7)
                    Spacer(minLength: 0)
                }
                .foregroundStyle(.white.opacity(0.85))
                .padding(.horizontal, width * 0.05)
                .frame(width: width, height: foot)
                .background(.black)
            }
        }
        .frame(width: width, height: height)
        .clipShape(.rect(cornerRadius: width * 0.05, style: .continuous))
        .task(id: "\(art.key)|\(Int(pixels))") {
            if let image = await CardImageLoader.shared.thumbnail(set: art.set, number: art.number, name: art.name,
                                                                  faceDown: art.faceDown, pixelWidth: pixels) {
                PortalPictures.store(image, art, pixels: pixels)
                loaded = (art.key, image)
            }
            guard showsArtist, !art.faceDown, PortalPictures.artist(art) == nil, !Task.isCancelled,
                  let name = await CardImageLoader.shared.artist(set: art.set, number: art.number, name: art.name) else { return }
            PortalPictures.remember(name, for: art)
            artist = (art.key, name)
        }
    }
}
