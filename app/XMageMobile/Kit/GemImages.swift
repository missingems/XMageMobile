import SwiftUI

@MainActor
enum GemImages {
    static func image(_ token: String, size: CGFloat) -> Image {
        let key = "\(token)@\(size)"
        if let cached = cache[key] { return Image(uiImage: cached) }
        let renderer = ImageRenderer(content: ManaGem(token: token, size: size))
        renderer.scale = 3
        guard let rendered = renderer.uiImage else { return Image(systemName: "circle.fill") }
        cache[key] = rendered
        return Image(uiImage: rendered)
    }

    private static var cache: [String: UIImage] = [:]
}
