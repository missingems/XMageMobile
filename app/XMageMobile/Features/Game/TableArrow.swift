import SwiftUI

struct TableArrow: Hashable {
    let from: CGPoint
    let to: CGPoint
    let color: Color
    var width: CGFloat = 9
    var bend: CGPoint?
}
