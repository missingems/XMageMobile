import simd

nonisolated struct Placement: Equatable, Sendable {
    var position: SIMD3<Float>
    var orientation = simd_quatf(angle: 0, axis: [0, 1, 0])
    var scale: Float = 1
    var kind: PieceKind
    var zone: SeatZone
    var ownerId: String?
    var card: Card?
    var glow: PieceGlow?
    var dimmed = false
    var faceDown = false
    var asleep = false
    var stackCount: Int?
    var pileCount: Int?
    var hidden = false
    var turn: Float = 0

    var footprint: SIMD2<Float> {
        let base: SIMD2<Float> = switch kind {
        case .handCard, .stackCard, .pileCard: [0.63, 0.88]
        case .token: [TableLayout.tokenWidth, TableLayout.tokenDepth]
        case .tile: [TileWall.width, TileWall.depth]
        case .pedestal: [0.8, 0.8]
        case .rift: [0.6, 0.6]
        }
        return base * scale
    }
}
