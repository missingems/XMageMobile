nonisolated enum TileWall {
    static let width: Float = 0.42
    static let depth: Float = 0.5
    static let thickness: Float = 0.12

    static func order(_ lands: [Card]) -> [Card] {
        var names: [String] = []
        var groups: [String: [Card]] = [:]
        for land in lands {
            if groups[land.name] == nil { names.append(land.name) }
            groups[land.name, default: []].append(land)
        }
        return names.flatMap { groups[$0] ?? [] }
    }
}
