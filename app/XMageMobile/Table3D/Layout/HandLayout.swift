import CoreGraphics

nonisolated enum HandLayout {
    static let raisedScale: CGFloat = 1.55

    static func slots(count: Int, metrics: ScreenMetrics, raised: Int? = nil) -> [HandSlot] {
        guard count > 0 else { return [] }
        let region = metrics.handRegion
        let width = metrics.handCardWidth
        let height = metrics.handCardHeight
        let available = max(0, region.upperBound - region.lowerBound - width)
        let step = count > 1 ? min(width * 0.82, available / CGFloat(count - 1)) : 0
        let middle = CGFloat(count - 1) / 2
        let centre = (region.lowerBound + region.upperBound) / 2
        let tilt = count > 1 ? min(0.075, 0.42 / Float(count)) : 0
        let top = metrics.viewport.height - metrics.handPeek - metrics.viewport.insetBottom
        return (0..<count).map { index in
            let distance = CGFloat(index) - middle
            var x = centre + distance * step
            let sag = middle > 0 ? pow(distance / middle, 2) * 13 * metrics.unit : 0
            let angle = tilt * Float(distance)
            if let raised, index != raised {
                let push = max(0, width * raisedScale * 0.55 + width * 0.3 - abs(CGFloat(index - raised)) * step)
                x += index < raised ? -push : push
                x = min(region.upperBound - width / 2 + 14, max(region.lowerBound + width / 2 - 14, x))
            }
            return HandSlot(center: CGPoint(x: x, y: top + height / 2 + sag - 4 * metrics.unit),
                            width: index == raised ? width * raisedScale : width, angle: angle)
        }
    }

    static func index(atX x: CGFloat, count: Int, metrics: ScreenMetrics, raised: Int? = nil) -> Int? {
        let slots = slots(count: count, metrics: metrics)
        guard let first = slots.first, let last = slots.last else { return nil }
        if let raised, slots.indices.contains(raised), abs(x - slots[raised].center.x) < metrics.handCardWidth * 0.42 {
            return raised
        }
        guard x > first.center.x - first.width / 2 - 8, x < last.center.x + last.width / 2 + 8 else { return nil }
        let step = count > 1 ? slots[1].center.x - slots[0].center.x : 0
        guard step > 0 else { return 0 }
        let left = first.center.x - first.width / 2
        return max(0, min(count - 1, Int((x - left) / step)))
    }
}
