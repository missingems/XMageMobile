import SwiftUI

enum TableArt {
    static func url(_ name: String, _ ext: String) -> URL? {
        Bundle.main.url(forResource: name, withExtension: ext, subdirectory: "Table")
            ?? Bundle.main.url(forResource: name, withExtension: ext)
    }

    static func image(_ name: String) -> UIImage? {
        if let cached = cache.object(forKey: name as NSString) { return cached }
        for ext in ["png", "heic", "jpg"] {
            guard let path = url(name, ext)?.path(percentEncoded: false),
                  let data = FileManager.default.contents(atPath: path),
                  let image = UIImage(data: data, scale: 3) else { continue }
            cache.setObject(image, forKey: name as NSString)
            return image
        }
        return nil
    }

    private static let cache = NSCache<NSString, UIImage>()
}
