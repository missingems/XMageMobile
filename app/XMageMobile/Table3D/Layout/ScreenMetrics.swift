import CoreGraphics

nonisolated struct ScreenMetrics: Equatable, Sendable {
    let viewport: TableViewport
    var isHandTucked = false

    var unit: CGFloat { viewport.unit }
    var topBand: CGFloat { 42 * unit + viewport.insetTop }
    var crowdedTopBand: CGFloat { 14 * unit + viewport.insetTop }
    var hubSize: CGSize { CGSize(width: 206 * hubUnit, height: 92 * hubUnit) }
    var hubWing: CGFloat { 60 * hubUnit }
    var hubUnit: CGFloat { viewport.verticalFold == nil ? unit : unit * 0.6 }
    var tableBottom: CGFloat { 40 * unit }
    var handPeek: CGFloat { (isHandTucked ? 34 : 86) * unit }
    var handCardWidth: CGFloat { (isHandTucked ? 58 : 90) * unit }
    var raisedCardWidth: CGFloat { 140 * unit }
    var draggedCardWidth: CGFloat { 95 * unit }
    var handCardHeight: CGFloat { handCardWidth / 0.716 }
    var portraitSize: CGFloat { 66 * unit }
    var dockWidth: CGFloat { 138 * unit }
    var leading: CGFloat { max(10, viewport.insetLeading) }
    var trailing: CGFloat { max(10, viewport.insetTrailing) }
    var bottom: CGFloat { max(8, viewport.insetBottom) }

    var topTrailing: CGFloat {
        max(trailing, viewport.trailingClearance(of: CGRect(x: viewport.width / 2, y: 0, width: viewport.width / 2, height: 46 * unit)))
    }

    var portraitRect: CGRect {
        CGRect(x: leading, y: viewport.height - bottom - portraitSize - 4, width: portraitSize + 26 * unit, height: portraitSize)
    }

    var dockRect: CGRect {
        CGRect(x: viewport.width - trailing - dockWidth, y: viewport.height - bottom - 112 * unit, width: dockWidth, height: 112 * unit)
    }

    func hubRect(around centre: CGPoint) -> CGRect {
        let size = hubSize
        let x = viewport.verticalFold.map { $0.minX - size.width / 2 - 4 } ?? centre.x
        return CGRect(x: x - size.width / 2, y: centre.y - size.height / 2, width: size.width, height: size.height)
    }

    func hubSeat(_ position: HubPosition, in hub: CGRect) -> CGRect {
        let row = hub.height * 0.34
        let inner = hub.width - hubWing * 2
        return switch position {
        case .left: CGRect(x: hub.minX, y: hub.minY, width: hubWing, height: hub.height)
        case .right: CGRect(x: hub.maxX - hubWing, y: hub.minY, width: hubWing, height: hub.height)
        case .top: CGRect(x: hub.minX + hubWing, y: hub.minY, width: inner, height: row)
        case .bottom: CGRect(x: hub.minX + hubWing, y: hub.maxY - row, width: inner, height: row)
        }
    }

    var handRegion: ClosedRange<CGFloat> {
        var low = portraitRect.maxX + 6
        let high = dockRect.minX - 8
        if let fold = viewport.verticalFold, high - fold.maxX > handCardWidth * 2 {
            low = max(low, fold.maxX + 4)
        }
        return low...max(low + 1, high)
    }

    func opponentRect(index: Int, of count: Int, projectedX: CGFloat) -> CGRect {
        let width = (count > 2 ? 128 : 156) * unit
        let height = 40 * unit
        let low = leading + width / 2 + 4
        let high = viewport.width - topTrailing - 96 * unit - width / 2
        var x = min(high, max(low, projectedX))
        if count > 1 {
            let step = min(width + 8, (high - low) / CGFloat(count - 1))
            let span = step * CGFloat(count - 1)
            let centre = min(high - span / 2, max(low + span / 2, viewport.width / 2 - 24 * unit))
            x = centre - span / 2 + step * CGFloat(index)
        }
        if let fold = viewport.verticalFold, x + width / 2 > fold.minX, x - width / 2 < fold.maxX {
            x = x < fold.midX ? fold.minX - width / 2 : fold.maxX + width / 2
        }
        return CGRect(x: x - width / 2, y: viewport.insetTop + 3, width: width, height: height)
    }
}
