import RealityKit
import UIKit

final class PiecePainter {
    let textures = TextureStore()
    var onChange: (() -> Void)?
    private var back: TextureResource?
    private var backLoading: [() -> Void] = []

    func paint(_ view: PieceView, visual: PieceVisual) {
        onChange?()
        let old = view.visual
        view.visual = visual
        if old.map(faceKey) != faceKey(visual) || old?.dimmed != visual.dimmed || old?.pileCount != visual.pileCount || old?.kind != visual.kind {
            paintBody(view, visual: visual)
        }
        paintShadow(view, visual: visual)
        if old?.glow != visual.glow || old?.kind != visual.kind { paintGlow(view, visual: visual) }
        if old.map(decorationKey) != decorationKey(visual) { paintDecorations(view, visual: visual) }
    }

    private func decorationKey(_ visual: PieceVisual) -> String {
        let counters = visual.counters.prefix(3).map { "\($0.name)\($0.count)" }.joined(separator: ",")
        let strength = "\(visual.power ?? "")/\(visual.toughness ?? "")/\(visual.damage)/\(visual.ptStyle)"
        let counts = "\(visual.stackCount ?? -1)/\(visual.pileCount ?? -1)"
        return "\(visual.kind)|\(strength)|\(visual.loyalty ?? "")|\(counters)|\(counts)|\(visual.asleep)|\(visual.turn)"
    }

    private func faceKey(_ visual: PieceVisual) -> String {
        "\(visual.kind)|\(visual.name)|\(visual.set ?? "")|\(visual.number ?? "")|\(visual.colorKey)|\(visual.faceDown)|\(visual.mana.joined())|\(visual.hasText)"
    }

    private func paintBody(_ view: PieceView, visual: PieceVisual) {
        let tint: UIColor = visual.dimmed ? UIColor(white: 0.55, alpha: 1) : .white
        let edge = Unlit.color(edgeColor(visual).scaled(visual.dimmed ? 0.55 : 1))
        let mesh: MeshResource = switch visual.kind {
        case .handCard, .stackCard: TableMeshes.card
        case .pileCard: TableMeshes.pile(height: min(0.34, 0.012 + Float(visual.pileCount ?? 1) * 0.005))
        case .token: TableMeshes.token
        case .tile: TableMeshes.tile
        case .pedestal: TableMeshes.pedestal
        case .rift: TableMeshes.rift
        }
        let key = faceKey(visual)
        let existing = textures.cached("face|" + key)
        let top: any RealityKit.Material = existing.map { Unlit.texture($0, tint: tint) } ?? Unlit.color(TableColors.color(visual.colorKey).scaled(visual.dimmed ? 0.55 : 1))
        let bottom: any RealityKit.Material = back.map { Unlit.texture($0, tint: tint) } ?? Unlit.color(TableColors.panel)
        view.body.model = ModelComponent(mesh: mesh, materials: [top, bottom, edge])
        if back == nil, visual.kind == .handCard || visual.kind == .stackCard || visual.faceDown {
            loadBack { [weak self, weak view] in
                guard let self, let view, let current = view.visual else { return }
                self.paintBody(view, visual: current)
            }
        }
        if visual.faceDown {
            if let back { replaceTop(view, Unlit.texture(back, tint: tint)) }
            return
        }
        if visual.kind == .rift {
            if let texture = textures.now("rift", make: FaceArtist.rift) { replaceTop(view, Unlit.texture(texture)) }
            return
        }
        guard existing == nil else { return }
        let generation = view.generation
        Task { [weak self, weak view] in
            guard let self else { return }
            let placeholder = await self.textures.texture("blank|" + key, make: self.composer(visual, art: nil))
            if let view, view.generation == generation, let current = view.visual, self.faceKey(current) == key, self.textures.cached("face|" + key) == nil, let placeholder {
                self.replaceTop(view, Unlit.texture(placeholder, tint: current.dimmed ? UIColor(white: 0.55, alpha: 1) : .white))
            }
            guard !visual.isAbility, !visual.name.isEmpty else { return }
            let variant: CardImageVariant = visual.kind == .token || visual.kind == .tile || visual.kind == .pedestal ? .artCrop : .normal
            guard let art = await CardImageLoader.shared.image(set: visual.set, number: visual.number, name: visual.name, variant: variant),
                  let texture = await self.textures.texture("face|" + key, make: self.composer(visual, art: art)),
                  let view, view.generation == generation, let current = view.visual, self.faceKey(current) == key else { return }
            self.replaceTop(view, Unlit.texture(texture, tint: current.dimmed ? UIColor(white: 0.55, alpha: 1) : .white))
        }
    }

    private func composer(_ visual: PieceVisual, art: UIImage?) -> @Sendable () -> CGImage? {
        let name = visual.name
        let colorKey = visual.colorKey
        let typeLine = visual.typeLine
        switch visual.kind {
        case .token:
            return { FaceArtist.token(art: art, name: name, colorKey: colorKey) }
        case .pedestal:
            return { FaceArtist.round(art: art, name: name, colorKey: colorKey) }
        case .tile:
            let mana = visual.mana
            let hasText = visual.hasText
            return { FaceArtist.tile(art: art, mana: mana, hasText: hasText) }
        default:
            return { FaceArtist.card(art: art, name: name, typeLine: typeLine, colorKey: colorKey) }
        }
    }

    private func replaceTop(_ view: PieceView, _ material: any RealityKit.Material) {
        guard var model = view.body.model, !model.materials.isEmpty else { return }
        model.materials[0] = material
        view.body.model = model
        onChange?()
    }

    private func edgeColor(_ visual: PieceVisual) -> UIColor {
        switch visual.kind {
        case .handCard, .stackCard: TableColors.ink
        case .pileCard: TableColors.paperDark
        case .token: TableColors.color(visual.colorKey).scaled(0.6)
        case .tile: TableColors.paperDark
        case .pedestal: TableColors.gold.scaled(0.75)
        case .rift: UIColor(red: 0.35, green: 0.2, blue: 0.6, alpha: 1)
        }
    }

    private func loadBack(_ completion: @escaping () -> Void) {
        backLoading.append(completion)
        guard backLoading.count == 1 else { return }
        Task {
            var texture: TextureResource?
            if let image = await CardImageLoader.shared.cardBack() {
                texture = await textures.texture("back", make: { FaceArtist.card(art: image, name: "", typeLine: "", colorKey: "land") })
            }
            if texture == nil {
                texture = await textures.texture("back-blank", make: { FaceArtist.card(art: nil, name: "", typeLine: "", colorKey: "land") })
            }
            back = texture
            let waiting = backLoading
            backLoading = []
            waiting.forEach { $0() }
        }
    }

    private func paintShadow(_ view: PieceView, visual: PieceVisual) {
        let wants = visual.kind == .token || visual.kind == .tile || visual.kind == .pileCard || visual.kind == .pedestal
        guard wants else {
            view.shadow?.removeFromParent()
            view.shadow = nil
            return
        }
        guard view.shadow == nil,
              let texture = textures.now("shadow", make: { FaceArtist.softShape(128, 128, inset: 26, radius: 22, blur: 22, color: UIColor.black.withAlphaComponent(0.7), hollow: false) })
        else { return }
        let shadow = ModelEntity(mesh: TableMeshes.quad, materials: [Unlit.texture(texture, transparent: true)])
        let size = footprint(visual.kind)
        shadow.scale = [size.x * 1.42, 1, size.y * 1.42]
        shadow.position = [0.05, 0.002, 0.09]
        view.root.addChild(shadow)
        view.shadow = shadow
    }

    private func footprint(_ kind: PieceKind) -> SIMD2<Float> {
        Placement(position: .zero, kind: kind, zone: .creature).footprint
    }

    private func paintGlow(_ view: PieceView, visual: PieceVisual) {
        guard let glow = visual.glow else {
            view.glow?.stopAllAnimations()
            view.glow?.removeFromParent()
            view.glow = nil
            return
        }
        let color: UIColor = switch glow {
        case .playable: TableColors.mint
        case .target: TableColors.azure
        case .attack: TableColors.rose
        case .selected: TableColors.gold
        }
        let round = visual.kind == .pedestal || visual.kind == .rift
        let size = footprint(visual.kind)
        let aspect = CGFloat(size.y / size.x)
        let width = 160
        let height = Int(160 * aspect)
        let thin = visual.kind == .handCard || visual.kind == .stackCard
        let inset: CGFloat = thin ? 14 : 26
        guard let texture = textures.now("glow|\(glow)|\(round)|\(height)|\(thin)", make: {
            FaceArtist.softShape(width, height, inset: inset, radius: round ? (CGFloat(width) - inset * 2) / 2 : 16, blur: thin ? 12 : 22, color: color, hollow: true)
        }) else { return }
        let entity = view.glow ?? ModelEntity()
        entity.stopAllAnimations()
        entity.model = ModelComponent(mesh: TableMeshes.quad, materials: [Unlit.texture(texture, transparent: true)])
        entity.scale = [size.x * Float(width) / Float(width - 2 * Int(inset)) * 1.02, 1, size.y * Float(height) / Float(height - 2 * Int(inset)) * 1.02]
        entity.position = [0, visual.kind == .handCard || visual.kind == .stackCard ? -0.003 : 0.006, 0]
        entity.components.set(OpacityComponent(opacity: 1))
        if view.glow == nil { view.root.addChild(entity) }
        view.glow = entity
        if glow == .target, !UIAccessibility.isReduceMotionEnabled,
           let pulse = try? AnimationResource.generate(with: FromToByAnimation<Float>(from: 1, to: 0.35, duration: 0.7, timing: .easeInOut, bindTarget: .opacity, repeatMode: .autoReverse)) {
            entity.playAnimation(pulse.repeat())
        }
    }

    private func paintDecorations(_ view: PieceView, visual: PieceVisual) {
        view.decorations.forEach { $0.removeFromParent() }
        view.decorations = []
        var size = footprint(visual.kind)
        if abs(visual.turn) > 0.1 { size = [size.y, size.x] }
        let upright = simd_quatf(angle: -visual.turn, axis: [0, 1, 0])
        let top: Float = switch visual.kind {
        case .token: 0.125
        case .tile: LandTile.thickness + 0.03
        case .pedestal: 0.19
        case .pileCard: min(0.34, 0.012 + Float(visual.pileCount ?? 1) * 0.005) + 0.03
        default: 0.03
        }
        if let power = visual.power, let toughness = visual.toughness {
            let value = "\(power)/\(toughness)"
            let fill = visual.ptStyle == "pt-hurt" ? TableColors.rose.scaled(0.75) : visual.ptStyle == "pt-boost" ? UIColor(red: 0.12, green: 0.54, blue: 0.42, alpha: 1) : TableColors.ink
            let toughnessShown = visual.damage > 0 ? "\(power)/\((Int(toughness) ?? 0) - visual.damage)" : value
            badge(view, visual.ptStyle, toughnessShown, CGSize(width: 192, height: 120), fill, width: size.x * (visual.kind == .handCard ? 0.4 : 0.56),
                  at: [size.x * 0.26, top, size.y * 0.42])
        }
        if let loyalty = visual.loyalty {
            badge(view, "loyalty", loyalty, CGSize(width: 144, height: 156), TableColors.night, width: size.x * 0.34, at: [size.x * 0.32, top + 0.004, size.y * 0.4])
        }
        for (index, counter) in visual.counters.prefix(3).enumerated() {
            let symbol = counter.name.hasPrefix("+") || counter.name.hasPrefix("-") ? "\(counter.name.prefix(1))\(counter.count)" : "\(counter.count)"
            badge(view, "counter", symbol, CGSize(width: 128, height: 128), TableColors.slate, width: size.x * 0.28,
                  at: [-size.x * 0.4 + Float(index) * size.x * 0.27, top + Float(index) * 0.002, -size.y * 0.4])
        }
        if let count = visual.stackCount {
            badge(view, "count", "×\(count)", CGSize(width: 156, height: 96), TableColors.night, width: size.x * 0.66, at: [0, top + 0.01, visual.kind == .tile ? size.y * 0.08 : size.y * 0.46])
        }
        if let count = visual.pileCount, visual.kind == .pileCard || visual.kind == .rift || (visual.kind == .pedestal && count > 1) {
            badge(view, "count", "\(count)", CGSize(width: 156, height: 96), TableColors.night, width: size.x * 0.66, at: [0, top, size.y * 0.42])
        }
        if visual.asleep {
            let texture = textures.now("zzz") { FaceArtist.glyph("z z", size: 56, color: TableColors.paper) }
            if let texture {
                let entity = ModelEntity(mesh: TableMeshes.quad, materials: [Unlit.texture(texture, transparent: true)])
                entity.scale = [0.5, 1, 0.5]
                entity.position = upright.act([size.x * 0.3, 0.2, -size.y * 0.45])
                entity.orientation = upright
                view.root.addChild(entity)
                view.decorations.append(entity)
                if !UIAccessibility.isReduceMotionEnabled {
                    var high = entity.transform
                    high.translation += upright.act([0.05, 0.05, -0.12])
                    if let drift = try? AnimationResource.generate(with: FromToByAnimation<Transform>(from: entity.transform, to: high, duration: 1.4, timing: .easeInOut, bindTarget: .transform, repeatMode: .autoReverse)) {
                        entity.playAnimation(drift.repeat())
                    }
                }
            }
        }
    }

    private func badge(_ view: PieceView, _ kind: String, _ value: String, _ size: CGSize, _ fill: UIColor, width: Float, at position: SIMD3<Float>) {
        guard let texture = textures.now("badge|\(kind)|\(value)", make: { FaceArtist.badge(size: size, text: value, fill: fill) }) else { return }
        let entity = ModelEntity(mesh: TableMeshes.quad, materials: [Unlit.texture(texture, transparent: true)])
        entity.scale = [width, 1, width * Float(size.height / size.width)]
        let upright = simd_quatf(angle: -(view.visual?.turn ?? 0), axis: [0, 1, 0])
        entity.position = upright.act(position)
        entity.orientation = upright
        view.root.addChild(entity)
        view.decorations.append(entity)
    }
}
