nonisolated enum LandStacks {
    static func group(_ lands: [Card]) -> [[Card]] {
        var order: [String] = []
        var buckets: [String: [Card]] = [:]
        for land in lands {
            let simple = land.counters.isEmpty && land.attachmentIds?.isEmpty != false && land.types == ["Land"] && !land.selected
            let key = simple ? "\(land.name)|\(land.isTapped)|\(land.isActionable)" : land.id
            if buckets[key] == nil { order.append(key) }
            buckets[key, default: []].append(land)
        }
        return order.compactMap { buckets[$0] }
    }
}
