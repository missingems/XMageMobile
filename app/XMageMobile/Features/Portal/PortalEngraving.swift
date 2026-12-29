import SwiftUI

struct PortalEngraving: ViewModifier, Animatable {
    let art: String
    let ball: PortalBall
    var tilt = 0.42
    var level: CGFloat = 1
    var phase: CGFloat = 0
    var swell: CGFloat = 0
    var hue: CGFloat = 0
    var quiet: CGFloat = 0
    var flash: CGFloat = 0
    var sand: CGFloat = 0
    var solid: CGFloat = 0

    var animatableData: AnimatablePair<CGFloat, AnimatablePair<CGFloat, CGFloat>> {
        get { .init(level, .init(hue, quiet)) }
        set {
            level = newValue.first
            hue = newValue.second.first
            quiet = newValue.second.second
        }
    }

    func body(content: Content) -> some View {
        content
            .frame(width: ball.size.width, height: ball.size.height)
            .background(.white.opacity(0.002))
            .layerEffect(ShaderLibrary.etched(.float2(ball.size), .float2(ball.mid), .float2(ball.reach), .float(tilt), .float(1),
                                              .float(level), .float(phase), .float(swell), .float(hue), .float(quiet), .float(flash),
                                              .float(sand), .float(solid), .image(PortalPictures.table(art))),
                         maxSampleOffset: ball.size)
            .overlay { PortalPictures.table("shine-\(art)").resizable() }
            .allowsHitTesting(false)
    }
}
