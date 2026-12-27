import CoreGraphics
import Metal
import OpaliaCore
import simd

/// Metal kaynaklarının tek sahibi: aygıt, boru hatları ve ortak gürültü dokusu.
@MainActor
final class RenderEngine {
    static let shared = RenderEngine()
    static let pixelFormat: MTLPixelFormat = .bgra8Unorm

    enum Pass: String, CaseIterable { case orb, bottle, spark, dome, constellation, curl, furniture }

    let device: MTLDevice
    let queue: MTLCommandQueue
    let noise: MTLTexture
    private let pipelines: [Pass: MTLRenderPipelineState]

    private init() {
        guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue(), let library = device.makeDefaultLibrary() else {
            fatalError("Metal kullanılamıyor")
        }
        self.device = device
        self.queue = queue
        do {
            pipelines = try Dictionary(uniqueKeysWithValues: Pass.allCases.map { pass in
                let descriptor = MTLRenderPipelineDescriptor()
                descriptor.label = pass.rawValue
                descriptor.vertexFunction = library.makeFunction(name: "\(pass.rawValue)Vertex")
                descriptor.fragmentFunction = library.makeFunction(name: "\(pass.rawValue)Fragment")
                let target = descriptor.colorAttachments[0]!
                target.pixelFormat = Self.pixelFormat
                target.isBlendingEnabled = true
                target.sourceRGBBlendFactor = .one
                target.sourceAlphaBlendFactor = .one
                target.destinationRGBBlendFactor = .oneMinusSourceAlpha
                target.destinationAlphaBlendFactor = .oneMinusSourceAlpha
                return (pass, try device.makeRenderPipelineState(descriptor: descriptor))
            })
        } catch {
            fatalError("Gölgelendirici kurulamadı: \(error)")
        }
        noise = Self.texture(device, .r16Float, side: NoiseMap.size)
        NoiseMap.values.map(Float16.init).withUnsafeBytes { bytes in
            noise.replace(region: MTLRegionMake2D(0, 0, NoiseMap.size, NoiseMap.size), mipmapLevel: 0, withBytes: bytes.baseAddress!, bytesPerRow: NoiseMap.size * 2)
        }
    }

    func use(_ pass: Pass, in encoder: MTLRenderCommandEncoder) { encoder.setRenderPipelineState(pipelines[pass]!) }

    func makeWarpTexture() -> MTLTexture { Self.texture(device, .rg16Float, side: ColorField.grid) }

    static func upload(_ warp: [SIMD2<Float>], to texture: MTLTexture) {
        let halves = warp.map { SIMD2<Float16>($0) }
        halves.withUnsafeBytes { bytes in
            texture.replace(region: MTLRegionMake2D(0, 0, ColorField.grid, ColorField.grid), mipmapLevel: 0, withBytes: bytes.baseAddress!, bytesPerRow: ColorField.grid * 4)
        }
    }

    private static func texture(_ device: MTLDevice, _ format: MTLPixelFormat, side: Int) -> MTLTexture {
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: format, width: side, height: side, mipmapped: false)
        descriptor.usage = .shaderRead
        descriptor.storageMode = .shared
        return device.makeTexture(descriptor: descriptor)!
    }

    /// Verilen alanı ekran dışında çizer ve bitmesini bekler.
    func renderOffscreen(width: Int, height: Int, readable: Bool, _ body: (MTLRenderCommandEncoder) -> Void) -> MTLTexture? {
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: Self.pixelFormat, width: max(1, width), height: max(1, height), mipmapped: false)
        descriptor.usage = [.renderTarget, .shaderRead]
        descriptor.storageMode = readable ? .shared : .private
        let pass = MTLRenderPassDescriptor()
        guard let texture = device.makeTexture(descriptor: descriptor), let buffer = queue.makeCommandBuffer() else { return nil }
        pass.colorAttachments[0].texture = texture
        pass.colorAttachments[0].loadAction = .clear
        pass.colorAttachments[0].storeAction = .store
        pass.colorAttachments[0].clearColor = MTLClearColorMake(0, 0, 0, 0)
        guard let encoder = buffer.makeRenderCommandEncoder(descriptor: pass) else { return nil }
        body(encoder)
        encoder.endEncoding()
        buffer.commit()
        buffer.waitUntilCompleted()
        return texture
    }
}

extension RenderEngine {
    /// Bir görüntüyü önceden çarpılmış saydamlıkla dokuya aktarır.
    func makeTexture(from image: CGImage) -> MTLTexture? {
        let width = image.width, height = image.height
        let info = CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4, space: space, bitmapInfo: info) else { return nil }
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: Self.pixelFormat, width: width, height: height, mipmapped: false)
        descriptor.usage = .shaderRead
        guard let data = context.data, let texture = device.makeTexture(descriptor: descriptor) else { return nil }
        texture.replace(region: MTLRegionMake2D(0, 0, width, height), mipmapLevel: 0, withBytes: data, bytesPerRow: width * 4)
        return texture
    }
}
