import RealityKit
import UIKit

final class TableFurniture {
    let root = Entity()
    private(set) var toys: [String: Entity] = [:]
    private var mats: [String: (theme: String, entity: Entity)] = [:]
    private var templates: [String: Entity] = [:]
    private var backdrop: ModelEntity?
    private let painter: PiecePainter

    static let toyPlaces: [(String, SIMD3<Float>)] = [
        ("candle", [-4.45, 0, -2.75]), ("sprout", [4.45, 0, -2.75]), ("bell", [4.5, 0, -0.05]),
        ("hourglass", [-4.5, 0, 0.55]), ("coins", [-4.45, 0, 2.55]), ("beetle", [4.45, 0, 2.5]),
    ]

    init(painter: PiecePainter) {
        self.painter = painter
    }

    func build() {
        Task {
            if let table = await model("table") {
                root.addChild(table)
            } else {
                addFallbackTable()
            }
            for (name, position) in Self.toyPlaces {
                let toy = await model("toy-\(name)") ?? fallbackToy()
                toy.position = position
                toy.name = name
                root.addChild(toy)
                toys[name] = toy
                painter.onChange?()
            }
        }
    }

    func setMats(_ seats: [String: SeatFrame], themes: [String: String]) {
        for (id, mat) in mats where seats[id] == nil {
            mat.entity.removeFromParent()
            mats[id] = nil
        }
        for (id, seat) in seats {
            let theme = themes[id] ?? "slate"
            let holder: Entity
            if let existing = mats[id], existing.theme == theme {
                holder = existing.entity
            } else {
                mats[id]?.entity.removeFromParent()
                holder = Entity()
                root.addChild(holder)
                mats[id] = (theme, holder)
                Task {
                    let mat = await model("mat-\(theme)") ?? fallbackMat(theme)
                    holder.addChild(mat)
                    painter.onChange?()
                }
            }
            holder.position = seat.origin + [0, 0.001, 0]
            holder.orientation = seat.rotation
            holder.scale = [seat.scale * seat.rowWidth / 6.1, seat.scale, seat.scale]
        }
    }

    func setBackdrop(camera: TableCamera) {
        let entity = backdrop ?? ModelEntity()
        let depth = camera.distance * 2.4
        let height = 2 * depth * tan(TableCamera.fieldOfView * .pi / 360)
        let width = height * Float(camera.size.width / max(1, camera.size.height))
        let image = TableArt.image("backdrop")
        let texture = painter.textures.now("backdrop") {
            image?.cgImage ?? FaceArtist.softShape(256, 128, inset: 0, radius: 0, blur: 1, color: TableColors.night, hollow: false)
        }
        entity.model = ModelComponent(mesh: TableMeshes.quad, materials: [texture.map { Unlit.texture($0) } ?? Unlit.color(TableColors.night)])
        entity.position = camera.position + camera.forward * depth
        entity.orientation = camera.facing
        entity.scale = [max(width, height * 2732 / 1024) * 1.08, 1, height * 1.08]
        if backdrop == nil {
            root.addChild(entity)
            backdrop = entity
        }
    }

    private func model(_ name: String) async -> Entity? {
        if let template = templates[name] { return template.clone(recursive: true) }
        guard let url = TableArt.url(name, "usdz"), let entity = try? await Entity(contentsOf: url) else { return nil }
        unlight(entity)
        templates[name] = entity
        return entity.clone(recursive: true)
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

    private func addFallbackTable() {
        let rim = ModelEntity(mesh: TableMeshes.slab(width: 10.2, depth: 7.2, height: 0.3, radius: 0.5),
                              materials: [Unlit.color(TableColors.walnut), Unlit.color(TableColors.walnut), Unlit.color(TableColors.walnut.scaled(0.6))])
        rim.position.y = -0.32
        let surface = ModelEntity(mesh: TableMeshes.slab(width: 9.6, depth: 6.6, height: 0.02, radius: 0.3),
                                  materials: [Unlit.color(TableColors.slate), Unlit.color(TableColors.slate), Unlit.color(TableColors.brass)])
        surface.position.y = -0.02
        root.addChild(rim)
        root.addChild(surface)
    }

    private func fallbackMat(_ theme: String) -> Entity {
        let colors = ["dawn": "w", "tide": "u", "gloom": "b", "ember": "r", "grove": "g", "prism": "gold"]
        let color = TableColors.color(colors[theme] ?? "artifact").scaled(0.6)
        return ModelEntity(mesh: TableMeshes.slab(width: 6.4, depth: 2.6, height: 0.02, radius: 0.18),
                           materials: [Unlit.color(color), Unlit.color(color), Unlit.color(TableColors.brass)])
    }

    private func fallbackToy() -> Entity {
        ModelEntity(mesh: TableMeshes.slab(width: 0.45, depth: 0.45, height: 0.28, radius: 0.22),
                    materials: [Unlit.color(TableColors.brass), Unlit.color(TableColors.brass), Unlit.color(TableColors.brassDark)])
    }
}
