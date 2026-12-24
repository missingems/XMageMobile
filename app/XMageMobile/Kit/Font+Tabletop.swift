import SwiftUI

extension Font {
    static func display(_ size: CGFloat) -> Font {
        .custom("Skranji-Bold", fixedSize: size)
    }

    static func display(_ size: CGFloat, relativeTo style: TextStyle) -> Font {
        .custom("Skranji-Bold", size: size, relativeTo: style)
    }

    static func body(_ size: CGFloat, weight: Font.Weight = .medium) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }
}
