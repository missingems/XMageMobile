import SwiftUI

nonisolated enum PortalStyle {
    static let accent = Color(red: 0.25, green: 0.62, blue: 1)
    static let danger = Color(red: 1, green: 0.27, blue: 0.23)
    static let capsule = Color.black.opacity(0.82)
    static let cardRatio: CGFloat = 1.393

    static func font(_ size: CGFloat, strong: Bool = true) -> Font {
        .custom(strong ? "Optima-ExtraBlack" : "Optima-Bold", fixedSize: size)
    }
}
