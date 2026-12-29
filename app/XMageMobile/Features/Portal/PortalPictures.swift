import SwiftUI

enum PortalPictures {
    private static let images = NSCache<NSString, UIImage>()
    private static var artists: [String: String] = [:]

    static func table(_ name: String) -> Image {
        Image(uiImage: TableArt.image("portal-\(name)") ?? UIImage())
    }

    static func bucket(_ points: CGFloat, scale: CGFloat) -> CGFloat {
        let pixels = points * scale
        return pixels <= 200 ? 200 : pixels <= 320 ? 300 : 488
    }

    static func cached(_ art: PortalArt, pixels: CGFloat) -> UIImage? {
        images.object(forKey: "\(Int(pixels))/\(art.key)" as NSString)
    }

    static func store(_ image: UIImage, _ art: PortalArt, pixels: CGFloat) {
        images.totalCostLimit = 96 << 20
        images.setObject(image, forKey: "\(Int(pixels))/\(art.key)" as NSString,
                         cost: Int(image.size.width * image.scale * image.size.height * image.scale) * 4)
    }

    static func artist(_ art: PortalArt) -> String? {
        artists[art.key]
    }

    static func remember(_ artist: String, for art: PortalArt) {
        artists[art.key] = artist
    }
}
