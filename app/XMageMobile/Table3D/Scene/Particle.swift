import RealityKit

struct Particle {
    let entity: Entity
    var velocity: SIMD3<Float>
    var spin: SIMD3<Float> = .zero
    var gravity: Float = 0
    var drag: Float = 0
    var growth: Float = 0
    var age: Float = 0
    var life: Float
    var fades = true

    mutating func step(_ dt: Float) -> Bool {
        age += dt
        velocity.y -= gravity * dt
        velocity *= max(0, 1 - drag * dt)
        entity.position += velocity * dt
        if growth != 0 { entity.scale += entity.scale * growth * dt }
        let angle = simd_length(spin)
        if angle > 0 { entity.orientation = simd_quatf(angle: angle * dt, axis: spin / angle) * entity.orientation }
        if gravity > 0, entity.position.y < 0.05 {
            entity.position.y = 0.05
            velocity = [velocity.x * 0.5, -velocity.y * 0.25, velocity.z * 0.5]
        }
        if fades { entity.components.set(OpacityComponent(opacity: max(0, 1 - pow(age / life, 2)))) }
        return age >= life
    }
}
