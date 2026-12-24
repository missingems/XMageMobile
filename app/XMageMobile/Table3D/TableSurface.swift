import RealityKit
import SwiftUI

struct TableSurface: View {
    let model: TableModel
    let input: TableInput

    @GestureState private var touching = false

    var body: some View {
        ZStack {
            RealityView { content in
                content.camera = .virtual
                content.add(model.scene.root)
                model.scene.attach(model.scene.root.scene)
            } update: { _ in
                model.scene.attach(model.scene.root.scene)
            }
            .accessibilityHidden(true)
            .allowsHitTesting(false)

            TableAccessibility(model: model, input: input)

            Color.clear
                .contentShape(.rect)
                .gesture(
                    DragGesture(minimumDistance: 0, coordinateSpace: .named("table"))
                        .updating($touching) { _, state, _ in state = true }
                        .onChanged { value in
                            input.began(value.startLocation)
                            input.moved(value.location)
                        }
                        .onEnded { value in input.ended(value.location) }
                )
                .accessibilityHidden(true)
        }
        .onChange(of: touching) { _, now in
            guard !now else { return }
            Task { input.cancel() }
        }
    }
}
