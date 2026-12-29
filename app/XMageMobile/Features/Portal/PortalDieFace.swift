import SwiftUI

struct PortalDieFace: View {
    let text: String
    let tone: PortalDie.Tone
    let reach: CGFloat
    let angle: Double

    var body: some View {
        let side = reach * 2.9
        let size = CGSize(width: side, height: side)
        Text(text)
            .font(PortalStyle.font(reach * 0.55))
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.4)
            .foregroundStyle(.white)
            .frame(width: reach * (text.count > 1 ? 0.62 : 0.5))
            .offset(y: reach * 0.075)
            .frame(width: side, height: side)
            .background(.white.opacity(0.002))
            .layerEffect(ShaderLibrary.die(.float2(size), .float(reach), .float(0.32), .float(angle),
                                           .color(tone.deep), .color(tone.bright), .image(PortalDigits.sheet)),
                         maxSampleOffset: size)
    }
}
