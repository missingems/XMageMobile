import UIKit

final class TableCanvasView: UIView {
    private let renderer: TableRenderer

    init(renderer: TableRenderer) {
        self.renderer = renderer
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        isAccessibilityElement = false
        layer.addSublayer(renderer.layer)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is unavailable")
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil {
            renderer.stop()
        } else {
            renderer.start()
            setNeedsLayout()
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard let window else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        renderer.layer.frame = bounds
        CATransaction.commit()
        renderer.resize(to: bounds.size, scale: window.screen.scale)
    }
}
