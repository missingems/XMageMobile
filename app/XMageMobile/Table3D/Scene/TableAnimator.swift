import Combine
import RealityKit

final class TableAnimator {
    private var motions: [ObjectIdentifier: Motion] = [:]
    private var particles: [Particle] = []
    private var retrying: Task<Void, Never>?
    private var subscription: (any Cancellable)?
    private var kickOffset: Float = 0
    private var kickVelocity: Float = 0
    private weak var camera: Entity?
    private var cameraHome: SIMD3<Float> = .zero
    var scene: RealityKit.Scene? {
        didSet {
            if scene != nil, !isIdle { wake() }
        }
    }
    var onIdle: (() -> Void)?
    #if DEBUG
    private var frames = 0
    private var busyTime: Float = 0
    #endif

    var isIdle: Bool { motions.isEmpty && particles.isEmpty && abs(kickOffset) < 0.001 && abs(kickVelocity) < 0.01 }

    func isMoving(_ entity: Entity) -> Bool {
        motions[ObjectIdentifier(entity)] != nil
    }

    func move(_ entity: Entity, to target: Pose, lift: Float = 0, stiffness: Float = 210, damping: Float = 22, onArrive: (() -> Void)? = nil) {
        let key = ObjectIdentifier(entity)
        var motion = motions[key] ?? Motion(entity: entity, target: target)
        motion.target = target
        motion.stiffness = stiffness
        motion.damping = damping
        motion.velocity.y += lift
        if let onArrive { motion.onArrive = onArrive }
        motions[key] = motion
        wake()
    }

    func place(_ entity: Entity, at pose: Pose) {
        motions[ObjectIdentifier(entity)] = nil
        entity.position = pose.position
        entity.orientation = pose.orientation
        entity.scale = SIMD3(repeating: pose.scale)
    }

    func forget(_ entity: Entity) {
        motions[ObjectIdentifier(entity)] = nil
    }

    func emit(_ particle: Particle) {
        particles.append(particle)
        wake()
    }

    func setCamera(_ camera: Entity, home: SIMD3<Float>) {
        self.camera = camera
        cameraHome = home
    }

    func kick() {
        kickVelocity -= 1.3
        wake()
    }

    private func retry() {
        guard retrying == nil else { return }
        retrying = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(100))
            guard let self else { return }
            self.retrying = nil
            if !self.isIdle { self.wake() }
        }
    }

    private func wake() {
        if scene == nil { scene = camera?.scene }
        guard subscription == nil, let scene else {
            if scene == nil { retry() }
            return
        }
        subscription = scene.subscribe(to: SceneEvents.Update.self) { [weak self] event in
            self?.tick(Float(event.deltaTime))
        }
    }

    private func tick(_ delta: Float) {
        let dt = min(delta, 1 / 30)
        #if DEBUG
        frames += 1
        busyTime += delta
        if busyTime >= 2 {
            print("table fps \(Int(Float(frames) / busyTime)) motions \(motions.count) particles \(particles.count)")
            frames = 0
            busyTime = 0
        }
        #endif
        let steps = 2
        for (key, var motion) in motions {
            var settled = false
            for _ in 0..<steps { settled = motion.step(dt / Float(steps)) }
            if settled {
                motions[key] = nil
            } else if motions[key] != nil {
                motions[key] = motion
            }
        }
        var alive: [Particle] = []
        for var particle in particles {
            if particle.step(dt) {
                particle.entity.removeFromParent()
            } else {
                alive.append(particle)
            }
        }
        particles = alive
        if let camera {
            kickVelocity += (-kickOffset * 420 - kickVelocity * 22) * dt
            kickOffset += kickVelocity * dt
            if abs(kickOffset) < 0.001 && abs(kickVelocity) < 0.01 {
                kickOffset = 0
                kickVelocity = 0
            }
            if !isMoving(camera) { camera.position = cameraHome + [0, kickOffset, 0] }
        }
        if isIdle {
            subscription?.cancel()
            subscription = nil
            #if DEBUG
            frames = 0
            busyTime = 0
            #endif
            onIdle?()
        }
    }
}
