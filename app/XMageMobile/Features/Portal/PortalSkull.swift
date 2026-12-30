import SwiftUI

nonisolated struct PortalSkull: Shape {
    func path(in rect: CGRect) -> Path {
        func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect {
            CGRect(x: rect.minX + x * rect.width, y: rect.minY + y * rect.height, width: w * rect.width, height: h * rect.height)
        }
        var head = Path(ellipseIn: box(0, 0, 1, 0.78))
        head = head.union(Path(roundedRect: box(0.24, 0.6, 0.52, 0.4), cornerRadius: rect.width * 0.08))
        let holes = [Path(ellipseIn: box(0.16, 0.33, 0.27, 0.27)), Path(ellipseIn: box(0.57, 0.33, 0.27, 0.27)),
                     Path(box(0.41, 0.82, 0.05, 0.18)), Path(box(0.54, 0.82, 0.05, 0.18)), Path(ellipseIn: box(0.455, 0.58, 0.09, 0.13))]
        for hole in holes {
            head = head.subtracting(hole)
        }
        return head
    }
}
