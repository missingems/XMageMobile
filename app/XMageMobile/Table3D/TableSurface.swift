import SwiftUI

struct TableSurface: View {
    let model: TableModel
    let input: TableInput
    let isCovered: Bool

    @GestureState private var touching = false

    var body: some View {
        ZStack {
            TableCanvas(renderer: model.scene.renderer, isCovered: isCovered)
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
