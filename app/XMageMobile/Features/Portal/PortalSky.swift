import UIKit

final class PortalSky: UIView {
    private let sheets: [(layer: CALayer, far: CGFloat)] = [("land", CGFloat(110), Float(1)), ("shade", 158, 0.35), ("clouds", 174, 0.3)].map { name, far, alpha in
        let layer = CALayer()
        layer.contents = TableArt.image("portal-\(name)")?.cgImage
        layer.contentsGravity = .resizeAspectFill
        layer.opacity = alpha
        return (layer, far)
    }
    private let deep = CALayer()
    private var tilt: PortalTilt?
    private var laid = CGSize.zero
    private var isRunning = true

    override init(frame: CGRect) {
        super.init(frame: frame)
        clipsToBounds = true
        isUserInteractionEnabled = false
        deep.anchorPoint = .zero
        layer.addSublayer(deep)
        sheets.forEach { deep.addSublayer($0.layer) }
    }

    required init?(coder: NSCoder) {
        nil
    }

    func apply(_ tilt: PortalTilt, isRunning: Bool) {
        if self.tilt != tilt {
            self.tilt = tilt
            laid = .zero
            setNeedsLayout()
        }
        guard self.isRunning != isRunning else { return }
        self.isRunning = isRunning
        pace()
    }

    private func pace() {
        if isRunning {
            guard deep.speed == 0 else { return }
            let paused = deep.timeOffset
            deep.speed = 1
            deep.timeOffset = 0
            deep.beginTime = 0
            deep.beginTime = deep.convertTime(CACurrentMediaTime(), from: nil) - paused
        } else {
            guard deep.speed != 0 else { return }
            let now = deep.convertTime(CACurrentMediaTime(), from: nil)
            deep.speed = 0
            deep.timeOffset = now
        }
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        guard window != nil else { return }
        laid = .zero
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard let tilt, bounds.size != laid else { return }
        laid = bounds.size
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        deep.transform = CATransform3DIdentity
        deep.frame = CGRect(origin: .zero, size: bounds.size)
        deep.transform = tilt.layer
        for sheet in sheets {
            sheet.layer.frame = CGRect(x: -bounds.width * 0.2, y: -bounds.height * 0.5, width: bounds.width * 1.4, height: bounds.height * 1.75)
        }
        CATransaction.commit()
        for sheet in sheets {
            let drift = CABasicAnimation(keyPath: "transform.translation")
            drift.fromValue = CGSize(width: -sheet.far, height: sheet.far * 0.4)
            drift.toValue = CGSize(width: sheet.far, height: -sheet.far * 0.4)
            drift.duration = 45
            drift.autoreverses = true
            drift.repeatCount = .infinity
            drift.isRemovedOnCompletion = false
            drift.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            drift.preferredFrameRateRange = CAFrameRateRange(minimum: 15, maximum: 30, preferred: 30)
            sheet.layer.add(drift, forKey: "drift")
        }
    }
}
