nonisolated struct RowLayout: Equatable, Sendable {
    var offsets: [Float]
    var scale: Float

    static func fit(count: Int, itemWidth: Float, width: Float, spacing: Float = 0.1, minimumVisible: Float = 0.55) -> RowLayout {
        guard count > 0 else { return RowLayout(offsets: [], scale: 1) }
        guard count > 1 else { return RowLayout(offsets: [0], scale: min(1, width / itemWidth)) }
        let gaps = Float(count - 1)
        var step = itemWidth + spacing
        var scale: Float = 1
        if itemWidth + gaps * step > width {
            step = (width - itemWidth) / gaps
            if step < itemWidth * minimumVisible {
                scale = width / (itemWidth + gaps * itemWidth * minimumVisible)
                step = itemWidth * minimumVisible * scale
            }
        }
        let span = step * gaps
        return RowLayout(offsets: (0..<count).map { Float($0) * step - span / 2 }, scale: scale)
    }
}
