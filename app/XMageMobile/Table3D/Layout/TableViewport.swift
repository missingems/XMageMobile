import CoreGraphics

nonisolated struct TableViewport: Equatable, Sendable {
    var size: CGSize
    var insetTop: CGFloat = 0
    var insetLeading: CGFloat = 0
    var insetBottom: CGFloat = 0
    var insetTrailing: CGFloat = 0
    var fold: CGRect?

    var width: CGFloat { size.width }
    var height: CGFloat { size.height }
    var unit: CGFloat { min(1.45, max(0.86, height / 466)) }

    var horizontalFold: CGRect? {
        guard let fold, fold.width >= fold.height else { return nil }
        return fold
    }

    var verticalFold: CGRect? {
        guard let fold, fold.height > fold.width else { return nil }
        return fold
    }
}
