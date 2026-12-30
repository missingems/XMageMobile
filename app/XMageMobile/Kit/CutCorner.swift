import SwiftUI

nonisolated struct CutCorner: InsettableShape {
    var size: CGFloat = 10
    var inset: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let box = rect.insetBy(dx: inset, dy: inset)
        let cut = min(max(0, size - inset * 0.586), min(box.width, box.height) / 2)
        var path = Path()
        path.move(to: CGPoint(x: box.minX + cut, y: box.minY))
        path.addLine(to: CGPoint(x: box.maxX - cut, y: box.minY))
        path.addLine(to: CGPoint(x: box.maxX, y: box.minY + cut))
        path.addLine(to: CGPoint(x: box.maxX, y: box.maxY - cut))
        path.addLine(to: CGPoint(x: box.maxX - cut, y: box.maxY))
        path.addLine(to: CGPoint(x: box.minX + cut, y: box.maxY))
        path.addLine(to: CGPoint(x: box.minX, y: box.maxY - cut))
        path.addLine(to: CGPoint(x: box.minX, y: box.minY + cut))
        path.closeSubpath()
        return path
    }

    func inset(by amount: CGFloat) -> CutCorner {
        CutCorner(size: size, inset: inset + amount)
    }
}
