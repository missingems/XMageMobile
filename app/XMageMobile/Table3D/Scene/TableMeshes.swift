import RealityKit
import simd

enum TableMeshes {
    static let card = slab(width: 0.63, depth: 0.88, height: 0.012, radius: 0.035)
    static let token = slab(width: TableLayout.tokenWidth, depth: TableLayout.tokenDepth, height: 0.1, radius: 0.11)
    static let coin = slab(width: TableLayout.coinSize, depth: TableLayout.coinSize, height: 0.085, radius: TableLayout.coinSize / 2)
    static let pedestal = slab(width: 0.8, depth: 0.8, height: 0.16, radius: 0.4)
    static let rift = slab(width: 0.6, depth: 0.6, height: 0.02, radius: 0.3)
    static let quad = MeshResource.generatePlane(width: 1, depth: 1)
    static let chip = MeshResource.generateBox(size: 1, cornerRadius: 0.15)
    private static var piles: [Int: MeshResource] = [:]

    static func pile(height: Float) -> MeshResource {
        let step = max(1, Int((height / 0.02).rounded()))
        if let mesh = piles[step] { return mesh }
        let mesh = slab(width: 0.63, depth: 0.88, height: Float(step) * 0.02, radius: 0.035)
        piles[step] = mesh
        return mesh
    }

    static func slab(width: Float, depth: Float, height: Float, radius: Float) -> MeshResource {
        let outline = outline(width: width, depth: depth, radius: radius)
        var parts: [MeshDescriptor] = []
        for (index, y) in [(0, height), (1, Float(0))] {
            var descriptor = MeshDescriptor()
            var positions: [SIMD3<Float>] = [[0, y, 0]]
            var uvs: [SIMD2<Float>] = [[0.5, 0.5]]
            for point in outline {
                positions.append([point.x, y, point.y])
                uvs.append([index == 0 ? point.x / width + 0.5 : 0.5 - point.x / width, 0.5 - point.y / depth])
            }
            var triangles: [UInt32] = []
            for i in 0..<outline.count {
                let a = UInt32(1 + i)
                let b = UInt32(1 + (i + 1) % outline.count)
                triangles += index == 0 ? [0, a, b] : [0, b, a]
            }
            descriptor.positions = MeshBuffer(positions)
            descriptor.textureCoordinates = MeshBuffer(uvs)
            descriptor.normals = MeshBuffer(Array(repeating: SIMD3<Float>(0, index == 0 ? 1 : -1, 0), count: positions.count))
            descriptor.primitives = .triangles(triangles)
            descriptor.materials = .allFaces(UInt32(index))
            parts.append(descriptor)
        }
        var side = MeshDescriptor()
        var positions: [SIMD3<Float>] = []
        var normals: [SIMD3<Float>] = []
        var triangles: [UInt32] = []
        for i in 0..<outline.count {
            let a = outline[i]
            let b = outline[(i + 1) % outline.count]
            let base = UInt32(positions.count)
            positions += [[a.x, height, a.y], [b.x, height, b.y], [a.x, 0, a.y], [b.x, 0, b.y]]
            let edge = b - a
            let normal = simd_normalize(SIMD3<Float>(-edge.y, 0, edge.x))
            normals += Array(repeating: normal, count: 4)
            triangles += [base, base + 2, base + 1, base + 1, base + 2, base + 3]
        }
        side.positions = MeshBuffer(positions)
        side.normals = MeshBuffer(normals)
        side.textureCoordinates = MeshBuffer(Array(repeating: SIMD2<Float>(0, 0), count: positions.count))
        side.primitives = .triangles(triangles)
        side.materials = .allFaces(2)
        parts.append(side)
        return (try? MeshResource.generate(from: parts)) ?? MeshResource.generateBox(width: width, height: height, depth: depth)
    }

    private static func outline(width: Float, depth: Float, radius: Float) -> [SIMD2<Float>] {
        let r = min(radius, min(width, depth) / 2)
        let steps = r >= min(width, depth) / 2 ? 10 : 5
        let centres: [(SIMD2<Float>, Float)] = [
            ([width / 2 - r, -depth / 2 + r], 0), ([-width / 2 + r, -depth / 2 + r], .pi / 2),
            ([-width / 2 + r, depth / 2 - r], .pi), ([width / 2 - r, depth / 2 - r], .pi * 1.5),
        ]
        var points: [SIMD2<Float>] = []
        for (centre, start) in centres {
            for step in 0...steps {
                let angle = start + Float(step) / Float(steps) * .pi / 2
                let point = centre + SIMD2(cos(angle), -sin(angle)) * r
                if let last = points.last, simd_distance(last, point) < 0.001 { continue }
                points.append(point)
            }
        }
        if let first = points.first, let last = points.last, simd_distance(first, last) < 0.001 { points.removeLast() }
        return points
    }
}
