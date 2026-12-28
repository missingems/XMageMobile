import simd

nonisolated struct SeatFrame: Equatable, Sendable {
    var origin: SIMD3<Float>
    var yaw: Float = 0
    var scale: Float = 1
    var facing: Float
    var rowWidth: Float = 6.1
    var sideX: Float = 3.72
    var style = SeatStyle.wide

    var rotation: simd_quatf { simd_quatf(angle: yaw, axis: [0, 1, 0]) }
    var ahead: SIMD3<Float> { rotation.act([0, 0, facing]) }

    var creatureRow: Float { style == .slim ? 0.32 : 0.62 }
    var otherRow: Float { -0.27 }
    var landRow: Float { style == .slim ? -0.46 : -0.97 }
    var back: Float { style == .slim ? -0.94 : -1.28 }
    var front: Float { style == .slim ? 0.82 : 1.13 }

    var landLean: Float {
        style == .side ? -0.55 : 0.85
    }

    func point(_ x: Float, _ forward: Float, _ height: Float = 0) -> SIMD3<Float> {
        origin + rotation.act([x * scale, height, facing * forward * scale])
    }

    func contains(_ ground: SIMD3<Float>, margin: Float = 0.1) -> Bool {
        let local = rotation.inverse.act(ground - origin) / scale
        let forward = local.z * facing
        return abs(local.x) < rowWidth / 2 + 0.15 + margin && forward > back - margin && forward < front + margin
    }

    func pile(_ zone: SeatZone) -> PileSpot {
        switch (style, zone) {
        case (.wide, .library): PileSpot(x: sideX, forward: -0.62, scale: 0.82)
        case (.wide, .graveyard): PileSpot(x: sideX, forward: 0.17, scale: 0.75)
        case (.wide, .exile): PileSpot(x: sideX, forward: 0.85, scale: 0.8)
        case (.wide, _): PileSpot(x: -sideX, forward: 0.5, scale: 1)
        case (.side, .command): PileSpot(x: -1.05, forward: 1.46, scale: 0.82)
        case (.side, .library): PileSpot(x: -0.25, forward: 1.46, scale: 0.78)
        case (.side, .graveyard): PileSpot(x: 0.45, forward: 1.46, scale: 0.78)
        case (.side, _): PileSpot(x: 1.12, forward: 1.46, scale: 0.78)
        case (.slim, .command): PileSpot(x: -sideX, forward: 0.1, scale: 0.86)
        case (.slim, .library): PileSpot(x: sideX, forward: 0.1, scale: 0.8)
        case (.slim, .graveyard): PileSpot(x: sideX + 0.6, forward: 0.1, scale: 0.8)
        case (.slim, _): PileSpot(x: -sideX - 0.72, forward: 0.1, scale: 0.8)
        }
    }

    static let duelMine = SeatFrame(origin: [0, 0, 1.72], facing: -1)
    static let duelTheirs = SeatFrame(origin: [0, 0, -1.42], facing: 1)

    static func arrange(_ count: Int) -> [SeatFrame] {
        guard count > 2 else { return Array([duelMine, duelTheirs].prefix(max(1, count))) }
        let mine = SeatFrame(origin: [0, 0, 1.86], scale: 0.94, facing: -1, rowWidth: 6.2, sideX: 3.72)
        let roomy = count == 3
        let scale: Float = roomy ? 0.78 : 0.72
        let sides = [Float(-1), 1].map { side in
            SeatFrame(origin: [side * (4.5 - 1.28 * scale), 0, roomy ? -1.2 : -1.0], yaw: side * .pi / 2, scale: scale, facing: -1,
                      rowWidth: 4.15, style: .side)
        }
        let across = SeatFrame(origin: [0, 0, -2.42], scale: 0.74, facing: 1, rowWidth: 4.5, sideX: 2.72, style: .slim)
        return roomy ? [mine] + sides : [mine, sides[0], across, sides[1]]
    }
}
