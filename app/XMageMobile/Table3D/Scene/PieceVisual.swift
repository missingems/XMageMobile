nonisolated struct PieceVisual: Hashable, Sendable {
    var kind: PieceKind
    var name: String
    var set: String?
    var number: String?
    var colorKey: String
    var typeLine: String
    var faceDown: Bool
    var dimmed: Bool
    var glow: PieceGlow?
    var asleep: Bool
    var power: String?
    var toughness: String?
    var ptStyle: String
    var loyalty: String?
    var damage: Int
    var counters: [Counter]
    var stackCount: Int?
    var pileCount: Int?
    var isAbility: Bool

    init(_ placement: Placement) {
        let card = placement.card
        kind = placement.kind
        name = card?.name ?? ""
        set = card?.set
        number = card?.number
        colorKey = TableColors.key(card?.colors ?? [], isLand: card?.isLand ?? false, isArtifact: card?.types.contains("Artifact") ?? false)
        if card?.isLand == true, kind == .coin {
            let basics = ["Plains": "w", "Island": "u", "Swamp": "b", "Mountain": "r", "Forest": "g"]
            colorKey = basics[name] ?? (card?.colorIdentity?.first?.lowercased()).flatMap { ["w", "u", "b", "r", "g"].contains($0) ? $0 : nil } ?? "c"
        }
        typeLine = card?.typeLine ?? ""
        faceDown = placement.faceDown
        dimmed = placement.dimmed
        glow = placement.glow
        asleep = placement.asleep
        let onTable = placement.zone == .creature || placement.zone == .permanent || placement.zone == .attached || placement.zone == .hand
        power = onTable && card?.showsPowerToughness == true ? card?.power : nil
        toughness = onTable && card?.showsPowerToughness == true ? card?.toughness : nil
        let boosted = card?.counters.contains { $0.name.hasPrefix("+") && $0.count > 0 } ?? false
        ptStyle = (card?.damage ?? 0) > 0 ? "pt-hurt" : boosted ? "pt-boost" : "pt"
        loyalty = placement.kind == .token ? card?.loyalty ?? card?.defense : nil
        damage = placement.kind == .token ? card?.damage ?? 0 : 0
        counters = placement.kind == .token || placement.kind == .coin ? card?.counters.filter { $0.name != "loyalty" && $0.count > 0 } ?? [] : []
        stackCount = placement.stackCount
        pileCount = placement.pileCount
        isAbility = card?.isAbility ?? false
        if placement.kind == .handCard { power = nil; toughness = nil }
    }
}
