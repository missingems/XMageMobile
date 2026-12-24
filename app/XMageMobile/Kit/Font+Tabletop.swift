import SwiftUI

extension Font {
    static func display(_ size: CGFloat) -> Font {
        .custom("Skranji-Bold", fixedSize: size)
    }

    static func display(_ size: CGFloat, relativeTo style: TextStyle) -> Font {
        .custom("Skranji-Bold", size: size, relativeTo: style)
    }
}
