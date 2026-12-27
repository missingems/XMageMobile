import RealityKit
import UIKit

struct TableEffects {
    let root: Entity
    let animator: TableAnimator
    let painter: PiecePainter

    private func soft(_ key: String, _ color: UIColor) -> UnlitMaterial? {
        painter.textures.now("soft|" + key) { FaceArtist.softShape(96, 96, inset: 30, radius: 18, blur: 24, color: color, hollow: false) }
            .map { Unlit.texture($0, transparent: true) }
    }

    func dust(at position: SIMD3<Float>, size: Float) {
        guard !UIAccessibility.isReduceMotionEnabled, let material = soft("dust", TableColors.parchment.withAlphaComponent(0.85)) else { return }
        for index in 0..<10 {
            let angle = Float(index) / 10 * 2 * .pi + Float.random(in: -0.25...0.25)
            let direction = SIMD3<Float>(cos(angle), 0, sin(angle))
            let puff = ModelEntity(mesh: TableMeshes.quad, materials: [material])
            puff.position = position + direction * size * 0.42 + [0, 0.05, 0]
            puff.scale = SIMD3(repeating: size * Float.random(in: 0.22...0.36))
            root.addChild(puff)
            animator.emit(Particle(entity: puff, velocity: direction * Float.random(in: 1...1.8) + [0, 0.35, 0], drag: 4.5, growth: 1.4, life: 0.5))
        }
    }

    func crumble(at position: SIMD3<Float>, color: UIColor, size: Float) {
        guard !UIAccessibility.isReduceMotionEnabled else { return }
        let materials = [Unlit.color(color), Unlit.color(color.scaled(0.6)), Unlit.color(TableColors.brass)]
        for index in 0..<16 {
            let chip = ModelEntity(mesh: TableMeshes.chip, materials: [materials[index % materials.count]])
            let offset = SIMD3<Float>(Float.random(in: -0.45...0.45), 0.05, Float.random(in: -0.35...0.35)) * size
            chip.position = position + offset
            chip.scale = SIMD3(repeating: size * Float.random(in: 0.08...0.17))
            root.addChild(chip)
            animator.emit(Particle(entity: chip, velocity: offset * 2.6 + [0, Float.random(in: 1.4...3), 0],
                                   spin: [Float.random(in: -7...7), Float.random(in: -7...7), Float.random(in: -7...7)],
                                   gravity: 9, life: 0.8))
        }
    }

    func flash(at position: SIMD3<Float>, size: Float) {
        guard let material = soft("flash", UIColor(red: 1, green: 0.85, blue: 0.6, alpha: 1)) else { return }
        let burst = ModelEntity(mesh: TableMeshes.quad, materials: [material])
        burst.position = position + [0, 0.22, 0]
        burst.scale = SIMD3(repeating: size * 1.1)
        root.addChild(burst)
        animator.emit(Particle(entity: burst, velocity: .zero, growth: 3.2, life: 0.28))
    }
}
