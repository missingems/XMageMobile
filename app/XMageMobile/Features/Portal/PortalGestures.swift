import SwiftUI

struct PortalGestures: ViewModifier {
    let target: PortalTarget
    let touch: PortalTouch

    @GestureState private var isTouching = false

    func body(content: Content) -> some View {
        content
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .named(PortalTable.space))
                    .updating($isTouching) { _, touching, _ in touching = true }
                    .onChanged { touch.changed(target, start: $0.startLocation, location: $0.location) }
                    .onEnded { touch.ended(at: $0.location) }
            )
            .onChange(of: isTouching) { _, touching in
                if !touching { touch.released(target) }
            }
    }
}
