import RealityKit
import UIKit

enum Unlit {
    private static let solid = UnlitMaterial(applyPostProcessToneMap: false)
    private static let clear: UnlitMaterial = {
        var material = solid
        material.blending = .transparent(opacity: .init(floatLiteral: 1))
        material.writesDepth = false
        return material
    }()
    private static var colors: [UIColor: UnlitMaterial] = [:]

    static func color(_ color: UIColor, opacity: Float = 1) -> UnlitMaterial {
        if opacity == 1, let ready = colors[color] { return ready }
        var material = solid
        material.color = .init(tint: color)
        if opacity < 1 {
            material.blending = .transparent(opacity: .init(floatLiteral: opacity))
        } else {
            colors[color] = material
        }
        return material
    }

    static func texture(_ texture: TextureResource, tint: UIColor = .white, transparent: Bool = false) -> UnlitMaterial {
        var material = transparent ? clear : solid
        material.color = .init(tint: tint, texture: .init(texture))
        return material
    }
}
