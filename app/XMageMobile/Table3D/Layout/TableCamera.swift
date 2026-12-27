import CoreGraphics
import simd

nonisolated struct TableCamera: Equatable, Sendable {
    static let pitch: Float = 58 * .pi / 180
    static let fieldOfView: Float = 30

    var target: SIMD3<Float>
    var distance: Float
    var size: CGSize

    var forward: SIMD3<Float> { [0, -sin(Self.pitch), -cos(Self.pitch)] }
    var up: SIMD3<Float> { [0, cos(Self.pitch), -sin(Self.pitch)] }
    var right: SIMD3<Float> { [1, 0, 0] }
    var position: SIMD3<Float> { target - forward * distance }
    var orientation: simd_quatf { simd_quatf(angle: -Self.pitch, axis: [1, 0, 0]) }
    var facing: simd_quatf { simd_quatf(angle: .pi / 2 - Self.pitch, axis: [1, 0, 0]) }
    var focal: Float { Float(size.height) / 2 / tan(Self.fieldOfView * .pi / 360) }

    func depth(of point: SIMD3<Float>) -> Float {
        simd_dot(point - position, forward)
    }

    func project(_ point: SIMD3<Float>) -> CGPoint {
        let relative = point - position
        let z = max(0.01, simd_dot(relative, forward))
        return CGPoint(x: size.width / 2 + CGFloat(focal * simd_dot(relative, right) / z),
                       y: size.height / 2 - CGFloat(focal * simd_dot(relative, up) / z))
    }

    func direction(through point: CGPoint) -> SIMD3<Float> {
        let x = Float(point.x - size.width / 2) / focal
        let y = Float(size.height / 2 - point.y) / focal
        return simd_normalize(forward + right * x + up * y)
    }

    func ground(at point: CGPoint, height: Float = 0) -> SIMD3<Float>? {
        let direction = direction(through: point)
        guard direction.y < -0.001 else { return nil }
        return position + direction * ((height - position.y) / direction.y)
    }

    func world(at point: CGPoint, depth: Float) -> SIMD3<Float> {
        let x = Float(point.x - size.width / 2) * depth / focal
        let y = Float(size.height / 2 - point.y) * depth / focal
        return position + forward * depth + right * x + up * y
    }

    func worldLength(_ points: CGFloat, depth: Float) -> Float {
        Float(points) * depth / focal
    }

    func rect(center: SIMD3<Float>, width: Float, depth: Float) -> CGRect {
        let corners = [SIMD3<Float>(-width / 2, 0, -depth / 2), [width / 2, 0, -depth / 2], [width / 2, 0, depth / 2], [-width / 2, 0, depth / 2]]
            .map { project(center + $0) }
        let xs = corners.map(\.x)
        let ys = corners.map(\.y)
        return CGRect(x: xs.min()!, y: ys.min()!, width: xs.max()! - xs.min()!, height: ys.max()! - ys.min()!)
    }

    static func fit(far: Float, near: Float, halfWidth: Float, farY: CGFloat, nearY: CGFloat, centreX: Float = 0, size: CGSize) -> TableCamera {
        var camera = TableCamera(target: [centreX, 0, (far + near) / 2], distance: 20, size: size)
        var low: Float = 4
        var high: Float = 90
        for _ in 0..<40 {
            camera.distance = (low + high) / 2
            camera.aim(z: far, atY: farY)
            if camera.project([centreX, 0, near]).y > nearY {
                low = camera.distance
            } else {
                high = camera.distance
            }
        }
        let widest = camera.project([centreX + halfWidth, 0, near]).x - camera.project([centreX, 0, near]).x
        let allowed = size.width / 2 - 6
        if widest > allowed {
            let middle = (farY + nearY) / 2
            var low = camera.distance
            var high = camera.distance * 4
            for _ in 0..<40 {
                camera.distance = (low + high) / 2
                camera.centre(far: far, near: near, atY: middle)
                if camera.project([centreX + halfWidth, 0, near]).x - size.width / 2 > allowed {
                    low = camera.distance
                } else {
                    high = camera.distance
                }
            }
        }
        return camera
    }

    mutating func aim(z: Float, atY y: CGFloat) {
        var low = z - 40
        var high = z + 40
        for _ in 0..<50 {
            target.z = (low + high) / 2
            if project([target.x, 0, z]).y < y {
                high = target.z
            } else {
                low = target.z
            }
        }
    }

    private mutating func centre(far: Float, near: Float, atY y: CGFloat) {
        var low = far - 40
        var high = near + 40
        for _ in 0..<50 {
            target.z = (low + high) / 2
            if (project([target.x, 0, far]).y + project([target.x, 0, near]).y) / 2 < y {
                high = target.z
            } else {
                low = target.z
            }
        }
    }
}
