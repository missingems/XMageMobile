import SwiftUI

struct TableCanvas: UIViewRepresentable {
    let renderer: TableRenderer
    let isCovered: Bool

    func makeUIView(context: Context) -> TableCanvasView {
        TableCanvasView(renderer: renderer)
    }

    func updateUIView(_ view: TableCanvasView, context: Context) {
        if renderer.isCovered != isCovered { renderer.isCovered = isCovered }
    }
}
