import SwiftUI

struct PortalWorld: UIViewRepresentable {
    let tilt: PortalTilt
    let isRunning: Bool

    func makeUIView(context: Context) -> PortalSky {
        let sky = PortalSky()
        sky.apply(tilt, isRunning: isRunning)
        return sky
    }

    func updateUIView(_ sky: PortalSky, context: Context) {
        sky.apply(tilt, isRunning: isRunning)
    }
}
