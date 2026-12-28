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
        let rail = ModelEntity(mesh: TableMeshes.slab(width: 10.3, depth: 7.3, height: 0.2, radius: 0.55),
                               materials: [Unlit.color(TableColors.panel), Unlit.color(TableColors.panel), Unlit.color(TableColors.ink)])
        rail.position.y = -0.22
        let felt = ModelEntity(mesh: TableMeshes.slab(width: 9.9, depth: 6.9, height: 0.02, radius: 0.4),
                               materials: [Unlit.color(TableColors.night), Unlit.color(TableColors.night), Unlit.color(TableColors.ink)])
        felt.position.y = -0.02
        root.addChild(backdrop)
        root.addChild(rail)
        root.addChild(felt)
        Task {
            guard let texture = await painter.textures.texture("felt", make: FaceArtist.felt) else { return }
            felt.model?.materials[0] = Unlit.texture(texture)
            painter.onChange?()
        }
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
