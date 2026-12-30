import CoreGraphics
import simd

nonisolated enum TableHitTest {
    static func rect(of placement: Placement, camera: TableCamera) -> CGRect {
        let half = placement.footprint / 2
        let flat = placement.kind == .handCard || placement.kind == .stackCard
        let corners: [SIMD3<Float>] = [[-half.x, 0, -half.y], [half.x, 0, -half.y], [half.x, 0, half.y], [-half.x, 0, half.y]]
        let points = corners.map { camera.project(placement.position + placement.orientation.act($0)) }
        let xs = points.map(\.x)
        let ys = points.map(\.y)
        let rect = CGRect(x: xs.min()!, y: ys.min()!, width: xs.max()! - xs.min()!, height: ys.max()! - ys.min()!)
        return flat ? rect : rect.insetBy(dx: -3, dy: -3)
    }

    static func contains(_ point: CGPoint, placement: Placement, camera: TableCamera, padding: Float = 0.05) -> Bool {
        let direction = camera.direction(through: point)
        let normal = placement.orientation.act([0, 1, 0])
        let denominator = simd_dot(direction, normal)
        guard abs(denominator) > 0.0001 else { return false }
        let t = simd_dot(placement.position - camera.position, normal) / denominator
        guard t > 0 else { return false }
        let local = placement.orientation.inverse.act(camera.position + direction * t - placement.position)
        let half = placement.footprint / 2
        return abs(local.x) <= half.x + padding && abs(local.z) <= half.y + padding
    }

    static func piece(at point: CGPoint, in layout: TableLayout, where accepts: (PieceID, Placement) -> Bool = { _, _ in true }) -> PieceID? {
        layout.pieces
            .filter { !$0.value.hidden && accepts($0.key, $0.value) && contains(point, placement: $0.value, camera: layout.camera) }
            .min { lhs, rhs in
                let a = priority(lhs.value)
                let b = priority(rhs.value)
                if a != b { return a > b }
                let da = layout.camera.depth(of: lhs.value.position) - lhs.value.position.y
                let db = layout.camera.depth(of: rhs.value.position) - rhs.value.position.y
                if da != db { return da < db }
                return String(describing: lhs.key) < String(describing: rhs.key)
            }?.key
    }

    private static func priority(_ placement: Placement) -> Int {
        switch placement.zone {
        case .hand: 4
        case .stack: 3
        case .creature, .permanent, .land: 2
        case .attached: 1
        default: 0
        }
    }
}
