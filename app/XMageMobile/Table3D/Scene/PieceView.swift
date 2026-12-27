import RealityKit

final class PieceView {
    let root = Entity()
    let body = ModelEntity()
    var shadow: ModelEntity?
    var glow: ModelEntity?
    var decorations: [ModelEntity] = []
    var visual: PieceVisual?
    var generation = 0

    init() {
        root.addChild(body)
    }

    func reset() {
        visual = nil
        generation += 1
        decorations.forEach { $0.removeFromParent() }
        decorations = []
        glow?.stopAllAnimations()
        glow?.removeFromParent()
        glow = nil
        shadow?.removeFromParent()
        shadow = nil
        body.stopAllAnimations()
        root.removeFromParent()
        root.isEnabled = true
    }
}
