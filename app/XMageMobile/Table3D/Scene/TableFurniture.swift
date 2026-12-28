import RealityKit
import UIKit

final class TableFurniture {
    let root = Entity()
    private var mats: [String: ModelEntity] = [:]
    private let backdrop = ModelEntity(mesh: TableMeshes.quad, materials: [Unlit.color(TableColors.ink)])
    private let painter: PiecePainter

    init(painter: PiecePainter) {
        self.painter = painter
    }

    func build() {
        root.addChild(backdrop)
        Task {
            guard let url = TableArt.url("table", "usdz"), let table = try? await Entity(contentsOf: url) else { return }
            unlight(table)
            root.addChild(table)
            painter.onChange?()
        }
    }

    private func unlight(_ entity: Entity) {
        if var model = entity.components[ModelComponent.self] {
            model.materials = model.materials.map { material in
                guard let lit = material as? PhysicallyBasedMaterial else { return material }
                var unlit = UnlitMaterial(applyPostProcessToneMap: false)
                unlit.color = .init(tint: lit.baseColor.tint, texture: lit.baseColor.texture)
                return unlit
            }
            entity.components.set(model)
        }
        entity.children.forEach(unlight)
    }

    func setMats(_ seats: [String: SeatFrame], themes: [String: String]) {
        for (id, mat) in mats where seats[id] == nil {
            mat.removeFromParent()
            mats[id] = nil
        }
        for (id, seat) in seats {
            let mat = mats[id] ?? ModelEntity()
            if mats[id] == nil {
                root.addChild(mat)
                mats[id] = mat
            }
            let width = seat.rowWidth + 0.3
            let depth = seat.front - seat.back
            let theme = themes[id] ?? "slate"
            let pixels = (Int(width * 128), Int(depth * 128))
            if let texture = painter.textures.now("mat|\(theme)|\(pixels)", make: { FaceArtist.mat(width: pixels.0, height: pixels.1, color: Self.color(theme)) }) {
                mat.model = ModelComponent(mesh: TableMeshes.quad, materials: [Unlit.texture(texture, transparent: true)])
            }
            mat.position = seat.point(0, (seat.front + seat.back) / 2, 0.001)
            mat.orientation = seat.rotation
            mat.scale = [width * seat.scale, 1, depth * seat.scale]
        }
    }

    func setBackdrop(camera: TableCamera) {
        let depth = camera.distance * 2.4
        let height = 2 * depth * tan(TableCamera.fieldOfView * .pi / 360)
        backdrop.position = camera.position + camera.forward * depth
        backdrop.orientation = camera.facing
        backdrop.scale = [height * Float(camera.size.width / max(1, camera.size.height)) * 1.1, 1, height * 1.1]
    }

    private static func color(_ theme: String) -> UIColor {
        let keys = ["dawn": "w", "tide": "u", "gloom": "b", "ember": "r", "grove": "g", "prism": "gold"]
        return keys[theme].map { TableColors.color($0).scaled(1.35) } ?? TableColors.line
    }
}
