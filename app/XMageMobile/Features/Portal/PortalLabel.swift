import SwiftUI

struct PortalLabel: View {
    let text: String
    let ball: PortalBall

    var body: some View {
        PortalScript(text: text, ball: ball, wide: 1.1, tall: 0.6, scale: 1.02)
            .frame(width: ball.size.width, height: ball.size.height)
            .background(.white.opacity(0.002))
            .layerEffect(ShaderLibrary.banded(.float2(ball.size), .float2(ball.mid), .float2(ball.reach)), maxSampleOffset: ball.size)
            .allowsHitTesting(false)
    }
}
