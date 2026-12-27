import SwiftUI

struct Floater: Identifiable {
    let id = UUID()
    let point: CGPoint
    let text: String
    let color: Color
    var size: CGFloat = 26
}
