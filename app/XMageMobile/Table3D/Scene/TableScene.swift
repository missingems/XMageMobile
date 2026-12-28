import RealityKit
import UIKit

final class TableScene {
    let root = Entity()
    let animator = TableAnimator()
    let painter = PiecePainter()
    let renderer: TableRenderer
    private let camera = PerspectiveCamera()
    private let pieceRoot = Entity()
    private let furniture: TableFurniture
    private(set) var effects: TableEffects
    private(set) var views: [PieceID: PieceView] = [:]
    private var pool: [PieceView] = []
    private var cameraPose: TableCamera?

    var reducesMotion: Bool { UIAccessibility.isReduceMotionEnabled }

    init() {
        renderer = TableRenderer(root: root, camera: camera)
        furniture = TableFurniture(painter: painter)
        effects = TableEffects(root: root, animator: animator, painter: painter)
        camera.camera.fieldOfViewInDegrees = TableCamera.fieldOfView
        camera.camera.fieldOfViewOrientation = .vertical
        camera.camera.near = 0.1
        camera.camera.far = 400
        root.addChild(camera)
        root.addChild(furniture.root)
        root.addChild(pieceRoot)
        furniture.build()
        animator.onWake = { [weak renderer] in renderer?.redraw() }
        painter.onChange = { [weak renderer] in renderer?.redraw() }
        renderer.onFrame = { [weak animator] in animator?.step($0) }
        renderer.hasGentleMotion = { [weak self] in
            guard let self, !self.reducesMotion else { return false }
            return self.views.values.contains { $0.visual?.glow == .target || $0.visual?.asleep == true }
        }
    }

    func setCamera(_ pose: TableCamera, animated: Bool) {
        guard cameraPose != pose else { return }
        let resized = cameraPose?.size != pose.size
        cameraPose = pose
        animator.setCamera(camera, home: pose.position)
        let target = Pose(position: pose.position, orientation: pose.orientation)
        if animated, !resized, !reducesMotion {
            animator.move(camera, to: target, stiffness: 90, damping: 19)
        } else {
            animator.place(camera, at: target)
        }
        furniture.setBackdrop(camera: pose)
    }

    func setMats(_ seats: [String: SeatFrame], themes: [String: String]) {
        furniture.setMats(seats, themes: themes)
        renderer.redraw()
    }

    func rename(_ old: String, to new: String) {
        guard views[.card(new)] == nil, let view = views.removeValue(forKey: .card(old)) else { return }
        views[.card(new)] = view
    }

    func view(_ id: PieceID) -> PieceView? {
        views[id]
    }

    func spawn(_ id: PieceID, at pose: Pose) {
        guard views[id] == nil else { return }
        let view = dequeue()
        views[id] = view
        animator.place(view.root, at: pose)
    }

    func place(_ id: PieceID, at pose: Pose) {
        guard let view = views[id] else { return }
        animator.place(view.root, at: pose)
    }

    func apply(_ id: PieceID, placement: Placement, animated: Bool, lift: Float = 0, direct: Bool = false, onArrive: (() -> Void)? = nil) {
        let existing = views[id]
        let view = existing ?? dequeue()
        views[id] = view
        let visual = PieceVisual(placement)
        if view.visual != visual { painter.paint(view, visual: visual) }
        view.root.isEnabled = !placement.hidden
        renderer.redraw()
        let pose = Pose(placement)
        if !animated || direct {
            animator.place(view.root, at: pose)
            onArrive?()
        } else if existing == nil, lift == 0, onArrive == nil {
            if reducesMotion {
                animator.place(view.root, at: pose)
            } else {
                animator.place(view.root, at: Pose(position: pose.position + [0, 0.35, 0], orientation: pose.orientation, scale: pose.scale * 0.6))
                animator.move(view.root, to: pose)
            }
        } else if reducesMotion {
            animator.move(view.root, to: pose, stiffness: 600, damping: 50, onArrive: onArrive)
        } else if view.root.position != pose.position || view.root.orientation != pose.orientation || view.root.scale.x != pose.scale || onArrive != nil {
            let hand = placement.kind == .handCard
            animator.move(view.root, to: pose, lift: lift, stiffness: hand ? 340 : 190, damping: hand ? 32 : 21, onArrive: onArrive)
        }
        if view.root.parent == nil { pieceRoot.addChild(view.root) }
    }

    func remove(_ id: PieceID) {
        guard let view = views.removeValue(forKey: id) else { return }
        recycle(view)
    }

    func retire(_ id: PieceID, toward pose: Pose, lift: Float = 3) {
        guard let view = views.removeValue(forKey: id) else { return }
        view.glow?.removeFromParent()
        view.glow = nil
        let generation = view.generation
        animator.move(view.root, to: pose, lift: lift, stiffness: 150, damping: 21)
        Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(520))
            guard let self, view.generation == generation else { return }
            self.recycle(view)
        }
    }

    func wiggle(_ name: String) {
        guard let toy = furniture.toys[name] else { return }
        let home = Pose(position: toy.position)
        toy.orientation = simd_quatf(angle: 0.28, axis: [0, 0, 1])
        animator.move(toy, to: home, lift: 2.2, stiffness: 160, damping: 9)
    }

    func toy(at point: CGPoint, camera: TableCamera) -> String? {
        TableFurniture.toyPlaces.first { place in
            let centre = camera.project(place.1 + [0, 0.2, 0])
            let edge = camera.project(place.1 + [0.36, 0.2, 0])
            return hypot(point.x - centre.x, point.y - centre.y) <= max(20, edge.x - centre.x)
        }?.0
    }

    #if DEBUG
    func verify(_ layout: TableLayout) {
        let wrong = layout.pieces.filter { id, placement in
            guard let view = views[id] else { return true }
            return simd_distance(view.root.position, placement.position) > 0.01
        }
        let extra = views.keys.filter { layout.pieces[$0] == nil }
        print("table verify pieces \(layout.pieces.count) wrong \(wrong.count) extra \(extra.count)")
    }
    #endif

    private func dequeue() -> PieceView {
        pool.popLast() ?? PieceView()
    }

    private func recycle(_ view: PieceView) {
        animator.forget(view.root)
        view.reset()
        renderer.redraw()
        if pool.count < 60 { pool.append(view) }
    }
}
