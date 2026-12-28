import CoreGraphics
import Metal

final class TableBuffers {
    private static let count = 5

    private let device = MTLCreateSystemDefaultDevice()
    private var buffers: [TableBuffer] = []
    private var size = (width: 0, height: 0)
    private weak var shown: TableBuffer?

    func resize(width: Int, height: Int) {
        guard size != (width, height) else { return }
        size = (width, height)
        buffers = []
    }

    func next() -> TableBuffer? {
        if let free = buffers.first(where: { !$0.isRendering && $0 !== shown && !$0.surface.isInUse }) { return free }
        guard buffers.count < Self.count, size.width > 1, size.height > 1, let device,
              let buffer = TableBuffer(device: device, width: size.width, height: size.height) else { return nil }
        buffers.append(buffer)
        return buffer
    }

    func show(_ buffer: TableBuffer) -> Bool {
        guard buffers.contains(where: { $0 === buffer }) else { return false }
        shown = buffer
        return true
    }
}
