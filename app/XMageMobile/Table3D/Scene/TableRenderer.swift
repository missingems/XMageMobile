import QuartzCore
import RealityKit
import UIKit

final class TableRenderer {
    private static let settleTime: CFTimeInterval = 0.6

    let layer = CALayer()
    var hasGentleMotion: () -> Bool = { false }
    var onFrame: ((Float) -> Void)?
    var isCovered = false {
        didSet { if !isCovered { redraw() } }
    }
    private let renderer: RealityRenderer?
    private let buffers = TableBuffers()
    private var link: CADisplayLink?
    private var activity = TableActivity.moving
    private var lastChange: CFTimeInterval = 0
    private var lastFrame: CFTimeInterval = 0
    private var framesInFlight = 0
    #if DEBUG
    private(set) static var framesDrawn = 0
    #endif

    init(root: Entity, camera: Entity) {
        renderer = try? RealityRenderer()
        renderer?.entities.append(contentsOf: [root])
        renderer?.activeCamera = camera
        renderer?.cameraSettings.antialiasing = .multisample4X
        renderer?.cameraSettings.colorBackground = .color(TableColors.night.cgColor)
        layer.isOpaque = true
    }

    func start() {
        guard link == nil else { return }
        let link = CADisplayLink(target: TableTicker { [weak self] in self?.tick($0) }, selector: #selector(TableTicker.tick))
        link.add(to: .main, forMode: .common)
        self.link = link
        lastFrame = 0
        redraw()
    }

    func stop() {
        link?.invalidate()
        link = nil
    }

    func resize(to size: CGSize, scale: CGFloat) {
        layer.contentsScale = scale
        buffers.resize(width: Int((size.width * scale).rounded()), height: Int((size.height * scale).rounded()))
        redraw()
    }

    func redraw() {
        lastChange = CACurrentMediaTime()
        if activity != .moving { settle(.moving) }
    }

    private func settle(_ activity: TableActivity) {
        self.activity = activity
        let rate = Float(activity.framesPerSecond ?? 120)
        link?.preferredFrameRateRange = activity == .moving
            ? CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
            : CAFrameRateRange(minimum: min(10, rate), maximum: max(10, rate), preferred: max(10, rate))
    }

    private func tick(_ link: CADisplayLink) {
        let now = link.timestamp
        if CACurrentMediaTime() - lastChange > Self.settleTime {
            let next: TableActivity = !isCovered && hasGentleMotion() ? .gentle : .still
            if next != activity { settle(next) }
        }
        let elapsed = lastFrame > 0 ? now - lastFrame : link.duration
        if activity == .still, let rate = activity.framesPerSecond, elapsed < 1 / rate { return }
        guard framesInFlight < 2, UIApplication.shared.applicationState != .background else { return }
        guard let buffer = buffers.next() else { return }
        lastFrame = now
        onFrame?(Float(elapsed))
        draw(into: buffer, elapsed: elapsed)
    }

    private func draw(into buffer: TableBuffer, elapsed: CFTimeInterval) {
        guard let renderer, let output = try? RealityRenderer.CameraOutput(.singleProjection(colorTexture: buffer.texture)) else { return }
        framesInFlight += 1
        buffer.isRendering = true
        do {
            try renderer.updateAndRender(deltaTime: elapsed, cameraOutput: output, onComplete: { [weak self] _ in
                DispatchQueue.main.async { self?.finish(buffer) }
            })
            #if DEBUG
            Self.framesDrawn += 1
            #endif
        } catch {
            framesInFlight -= 1
            buffer.isRendering = false
        }
    }

    private func finish(_ buffer: TableBuffer) {
        framesInFlight -= 1
        buffer.isRendering = false
        guard buffers.show(buffer) else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer.contents = buffer.surface
        CATransaction.commit()
    }
}
