import RealityKit
import UIKit

final class TextureStore {
    private let limit = 180 * 1024 * 1024
    private var total = 0
    private var entries: [String: (texture: TextureResource, cost: Int, used: Int)] = [:]
    private var running: [String: Task<TextureResource?, Never>] = [:]
    private var clock = 0

    func cached(_ key: String) -> TextureResource? {
        guard var entry = entries[key] else { return nil }
        clock += 1
        entry.used = clock
        entries[key] = entry
        return entry.texture
    }

    func texture(_ key: String, make: @escaping @Sendable () -> CGImage?) async -> TextureResource? {
        if let texture = cached(key) { return texture }
        if let task = running[key] { return await task.value }
        let task = Task { () -> TextureResource? in
            guard let image = await Task.detached(priority: .userInitiated, operation: { make() }).value else { return nil }
            return try? await TextureResource(image: image, options: .init(semantic: .color))
        }
        running[key] = task
        let texture = await task.value
        running[key] = nil
        if let texture { store(texture, key: key) }
        return texture
    }

    func now(_ key: String, make: () -> CGImage?) -> TextureResource? {
        if let texture = cached(key) { return texture }
        guard let image = make(), let texture = try? TextureResource(image: image, options: .init(semantic: .color)) else { return nil }
        store(texture, key: key)
        return texture
    }

    private func store(_ texture: TextureResource, key: String) {
        clock += 1
        let cost = texture.width * texture.height * 16 / 3
        total += cost - (entries[key]?.cost ?? 0)
        entries[key] = (texture, cost, clock)
        while total > limit, let oldest = entries.min(by: { $0.value.used < $1.value.used }), oldest.key != key {
            total -= oldest.value.cost
            entries[oldest.key] = nil
        }
    }
}
