import SwiftUI

extension Font {
    static func display(_ size: CGFloat) -> Font {
        .custom("Rubik-Bold", fixedSize: size)
    }

    static func display(_ size: CGFloat, relativeTo style: TextStyle) -> Font {
        .custom("Rubik-Bold", size: size, relativeTo: style)
    }

    static func body(_ size: CGFloat, weight: Font.Weight = .medium) -> Font {
        let light: Set<Font.Weight> = [.ultraLight, .thin, .light, .regular, .medium]
        return .custom(light.contains(weight) ? "Rubik-Medium" : "Rubik-Bold", fixedSize: size)
    }
}
