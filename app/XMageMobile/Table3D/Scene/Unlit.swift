import RealityKit
import UIKit

enum Unlit {
    static func color(_ color: UIColor, opacity: Float = 1) -> UnlitMaterial {
        var material = UnlitMaterial(applyPostProcessToneMap: false)
        material.color = .init(tint: color)
        if opacity < 1 { material.blending = .transparent(opacity: .init(floatLiteral: opacity)) }
        return material
    }

    static func texture(_ texture: TextureResource, tint: UIColor = .white, transparent: Bool = false) -> UnlitMaterial {
        var material = UnlitMaterial(applyPostProcessToneMap: false)
        material.color = .init(tint: tint, texture: .init(texture))
        if transparent {
            material.blending = .transparent(opacity: .init(floatLiteral: 1))
            material.writesDepth = false
        }
        return material
    }
}
