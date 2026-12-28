nonisolated enum HubPosition: Hashable, Sendable {
    case bottom, left, top, right

    static func positions(_ count: Int) -> [HubPosition] {
        count == 3 ? [.bottom, .left, .right] : [.bottom, .left, .top, .right]
    }
}
