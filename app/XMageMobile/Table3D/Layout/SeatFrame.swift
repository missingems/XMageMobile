import simd

nonisolated struct SeatFrame: Equatable, Sendable {
    var origin: SIMD3<Float>
    var yaw: Float
    var scale: Float
    var facing: Float

    var rotation: simd_quatf { simd_quatf(angle: yaw, axis: [0, 1, 0]) }

    func point(_ x: Float, _ forward: Float, _ height: Float = 0) -> SIMD3<Float> {
        origin + rotation.act([x * scale, height, facing * forward * scale])
    }

    static func mine() -> SeatFrame {
        SeatFrame(origin: [0, 0, 1.42], yaw: 0, scale: 1, facing: -1)
    }

    static func opponents(_ count: Int) -> [SeatFrame] {
        switch count {
        case ..<2:
            return [SeatFrame(origin: [0, 0, -1.42], yaw: 0, scale: 1, facing: 1)]
        case 2:
            return [-1, 1].map { side in
                SeatFrame(origin: [Float(side) * 2.4, 0, -1.55], yaw: Float(-side) * 10 * .pi / 180, scale: 0.68, facing: 1)
            }
        default:
            return [-1, 0, 1].map { side in
                SeatFrame(origin: [Float(side) * 3.2, 0, side == 0 ? -1.85 : -1.45], yaw: Float(-side) * 22 * .pi / 180, scale: 0.48, facing: 1)
            }
        }
    }
}
