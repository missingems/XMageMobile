import SwiftUI

struct PressStyle: ButtonStyle {
    var travel: CGFloat = 4
    var sound: Sound = .buttonUp

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .offset(y: configuration.isPressed ? travel : 0)
            .scaleEffect(configuration.isPressed ? 0.975 : 1)
            .brightness(configuration.isPressed ? -0.05 : 0)
            .animation(.spring(duration: 0.2, bounce: 0.3), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, pressed in
                SoundBox.shared.play(pressed ? .buttonDown : sound)
                if pressed { Haptics.light() } else { Haptics.rigid(0.6) }
            }
    }
}

extension ButtonStyle where Self == PressStyle {
    static var press: PressStyle { PressStyle() }
}
