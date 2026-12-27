import RealityKit

struct Motion {
    let entity: Entity
    var target: Pose
    var velocity: SIMD3<Float> = .zero
    var scaleVelocity: Float = 0
    var stiffness: Float = 210
    var damping: Float = 22
    var onArrive: (() -> Void)?

    mutating func step(_ dt: Float) -> Bool {
        let offset = target.position - entity.position
        velocity += (offset * stiffness - velocity * damping) * dt
        entity.position += velocity * dt
        let current = entity.scale.x
        scaleVelocity += ((target.scale - current) * stiffness - scaleVelocity * damping) * dt
        entity.scale = SIMD3(repeating: current + scaleVelocity * dt)
        entity.orientation = simd_slerp(entity.orientation, target.orientation, 1 - exp(-dt * 16))
        if simd_length(target.position - entity.position) < 0.12, let arrive = onArrive {
            onArrive = nil
            arrive()
        }
        let settled = simd_length(target.position - entity.position) < 0.002 && simd_length(velocity) < 0.03
            && abs(target.scale - entity.scale.x) < 0.002 && abs(simd_dot(entity.orientation.vector, target.orientation.vector)) > 0.99999
        if settled {
            entity.position = target.position
            entity.orientation = target.orientation
            entity.scale = SIMD3(repeating: target.scale)
        }
        return settled
    }
}
