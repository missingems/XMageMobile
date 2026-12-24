import simd

nonisolated struct Pose: Equatable, Sendable {
    var position: SIMD3<Float>
    var orientation: simd_quatf
    var scale: Float

    init(position: SIMD3<Float>, orientation: simd_quatf = simd_quatf(angle: 0, axis: [0, 1, 0]), scale: Float = 1) {
        self.position = position
        self.orientation = orientation
        self.scale = scale
    }

    init(_ placement: Placement) {
        self.init(position: placement.position, orientation: placement.orientation, scale: placement.scale)
    }
}
