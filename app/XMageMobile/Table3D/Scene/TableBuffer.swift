import IOSurface
import Metal

nonisolated final class TableBuffer: @unchecked Sendable {
    let surface: IOSurface
    let texture: any MTLTexture
    @MainActor var isRendering = false

    init?(device: any MTLDevice, width: Int, height: Int) {
        guard let surface = IOSurface(properties: [
            .width: width, .height: height, .bytesPerElement: 4, .pixelFormat: 0x4247_5241 as UInt32,
        ]) else { return nil }
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm_srgb, width: width, height: height, mipmapped: false)
        descriptor.usage = [.renderTarget, .shaderRead, .shaderWrite]
        descriptor.storageMode = .shared
        guard let texture = device.makeTexture(descriptor: descriptor, iosurface: surface, plane: 0) else { return nil }
        self.surface = surface
        self.texture = texture
    }
}
