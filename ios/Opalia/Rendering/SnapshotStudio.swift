import Metal
import OpaliaCore
import UIKit

/// Duran küre, şişe, raf ve fanus görselleri. Aynı istek ikinci kez çizilmez.
@MainActor
final class SnapshotStudio {
    static let shared = SnapshotStudio()

    private enum Key: Hashable {
        case orb(OrbLook?, pixels: Int)
        case bottle(HexColor, BottleShape, pixels: Int)
        case furniture(FurniturePart, width: Int, height: Int)
    }

    private let engine = RenderEngine.shared
    private let painter = OrbPainter()
    private let emptyField = ColorField(seed: 5)
    private var images: [Key: UIImage] = [:]

    func orb(_ look: OrbLook?, size: CGFloat, scale: CGFloat) -> UIImage {
        let pixels = max(8, Int((size * scale).rounded())), look = look.flatMap { $0.mix.isEmpty ? nil : $0 }
        return cached(.orb(look, pixels: pixels)) { orb(look, field: look?.makeField(small: size < 60), pixels: pixels, scale: scale) }
    }

    /// `field` yoksa boş cam çizilir.
    private func orb(_ look: OrbLook?, field: ColorField?, pixels: Int, scale: CGFloat) -> UIImage {
        var frame = OrbFrame.empty
        if let look { frame = OrbFrame(colors: look.mix.map(\.color), texture: look.texture) }
        return image(width: pixels, height: pixels, scale: scale) { encoder in
            let middle = Double(pixels) / 2
            self.painter.draw(frame, field: field ?? self.emptyField, center: SIMD2(middle, middle), radius: middle * 0.985, in: encoder)
        }
    }

    /// Widget için PNG. Renk çözümü ve sıkıştırma arka planda yapılır, arayüzü bekletmez. Çizilemezse `nil`.
    func picture(_ look: OrbLook, pixels: Int) async -> Data? {
        let look = look.mix.isEmpty ? nil : look
        var field: ColorField?
        if let look { field = await Task.detached(priority: .userInitiated) { FieldBatch([look], small: pixels < 180) }.value.fields.first }
        let image = orb(look, field: field, pixels: pixels, scale: 1)
        return await Task.detached(priority: .userInitiated) { image.pngData() }.value
    }

    func bottle(_ color: HexColor, shape: BottleShape, width: CGFloat, scale: CGFloat) -> UIImage {
        let half = BottleFrame.shelfHalf, w = max(8, Int((width * scale).rounded())), unit = Double(w) / 2 / Double(half.x)
        let h = Int((unit * Double(half.y) * 2).rounded())
        return cached(.bottle(color, shape, pixels: w)) {
            image(width: w, height: h, scale: scale) { encoder in
                BottleFrame(color: color, shape: shape, samples: 3).draw(center: SIMD2(Double(w), Double(h)) / 2, half: half, unit: unit, in: encoder)
            }
        }
    }

    func shelf(_ metrics: ShelfMetrics, width: CGFloat, scale: CGFloat) -> UIImage {
        furniture(.shelf, size: CGSize(width: width, height: metrics.height), half: SIMD2(Float(width), Float(metrics.height)) / Float(metrics.unit * 2), board: metrics.halfSize(width: width), scale: scale)
    }

    func dome(_ part: FurniturePart, radius: CGFloat, scale: CGFloat) -> UIImage {
        let (half, center) = DomeFurniture.frame(part)
        return furniture(part, size: CGSize(width: radius * CGFloat(half.x) * 2, height: radius * CGFloat(half.y) * 2), half: half, center: center, scale: scale)
    }

    private func furniture(_ part: FurniturePart, size: CGSize, half: SIMD2<Float>, center: SIMD2<Float> = .zero, board: SIMD3<Float> = .one, scale: CGFloat) -> UIImage {
        let width = max(8, Int((size.width * scale).rounded())), height = max(8, Int((size.height * scale).rounded()))
        return cached(.furniture(part, width: width, height: height)) {
            image(width: width, height: height, scale: scale) { encoder in
                var u = FurnitureUniforms(extent: half, offset: center, board: board, pixel: half.x * 2 / Float(width), part: part.rawValue)
                self.engine.use(.furniture, in: encoder)
                encoder.setVertexBytes(&u, length: MemoryLayout<FurnitureUniforms>.stride, index: 0)
                encoder.setFragmentBytes(&u, length: MemoryLayout<FurnitureUniforms>.stride, index: 0)
                encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
            }
        }
    }

    private func cached(_ key: Key, _ make: () -> UIImage) -> UIImage {
        if let image = images[key] { return image }
        if images.count > 700 { images.removeAll() }
        let image = make()
        images[key] = image
        return image
    }

    private func image(width: Int, height: Int, scale: CGFloat, _ body: (MTLRenderCommandEncoder) -> Void) -> UIImage {
        guard let texture = engine.renderOffscreen(width: width, height: height, readable: true, body) else { return UIImage() }
        let row = width * 4
        var bytes = [UInt8](repeating: 0, count: row * height)
        texture.getBytes(&bytes, bytesPerRow: row, from: MTLRegionMake2D(0, 0, width, height), mipmapLevel: 0)
        let info = CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
        guard let provider = CGDataProvider(data: Data(bytes) as CFData), let space = CGColorSpace(name: CGColorSpace.sRGB),
              let image = CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: row, space: space, bitmapInfo: info,
                                  provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
        else { return UIImage() }
        return UIImage(cgImage: image, scale: scale, orientation: .up)
    }

    // MARK: Fanus atlası

    struct Atlas {
        let texture: MTLTexture
        let columns: Int
        /// Son hücre: tüm kürelerin üstüne binen cam parlaması.
        let glossCell: SIMD2<Float>

        func cell(_ index: Int) -> SIMD2<Float> { SIMD2(Float(index % columns), Float(index / columns)) }
    }

    /// Tüm küreleri tek dokuya dizer. Renk çözümü arka planda ve paralel yapılır.
    func atlas(_ looks: [OrbLook], cellPixels: Int) async -> Atlas? {
        let columns = max(1, Int(Double(looks.count + 1).squareRoot().rounded(.up)))
        let cell = min(cellPixels, 4096 / columns), side = cell * columns
        let fields = await Task.detached(priority: .userInitiated) { FieldBatch(looks) }.value.fields
        guard !Task.isCancelled else { return nil }
        let texture = engine.renderOffscreen(width: side, height: side, readable: false) { encoder in
            func place(_ index: Int) -> SIMD2<Double> { SIMD2(Double(index % columns) + 0.5, Double(index / columns) + 0.5) * Double(cell) }
            for (index, look) in looks.enumerated() {
                // Her kürenin kendi ızgarası var; doku, çizim bitene kadar değişmemeli.
                OrbPainter().draw(OrbFrame(colors: look.mix.map(\.color), texture: look.texture, layer: .paintOnly), field: fields[index],
                                  center: place(index), radius: Double(cell) / 2 * 0.985, in: encoder)
            }
            OrbPainter().draw(OrbFrame(layer: .glassOnly), field: self.emptyField, center: place(looks.count), radius: Double(cell) / 2 * 0.985, in: encoder)
        }
        guard let texture else { return nil }
        return Atlas(texture: texture, columns: columns, glossCell: SIMD2(Float(looks.count % columns), Float(looks.count / columns)))
    }
}

extension SnapshotStudio {
    /// Çok sayıda küreyi tek seferde verilen yerlere dizer. Ölçüler piksel, başlangıç sol üst.
    func orbs(_ looks: [OrbLook], at centers: [SIMD2<Double>], radius: Double, width: Int, height: Int, scale: CGFloat) async -> UIImage? {
        guard !looks.isEmpty, looks.count == centers.count, let atlas = await atlas(looks, cellPixels: max(24, Int(radius * 2.1))) else { return nil }
        // Fanusun boru hattı kullanılır; en öndeki derinlik küreleri karartmaz.
        let depth: Float = 1, lens = Float(3.6 / 2.6)
        let instances = centers.enumerated().map { index, center -> DomeInstance in
            var orb = DomeInstance()
            orb.position = SIMD3(Float(center.x) / lens, -Float(center.y) / lens, depth)
            orb.cell = atlas.cell(index)
            return orb
        }
        var u = DomeUniforms(viewport: SIMD2(Float(width), Float(height)), center: .zero, glossCell: atlas.glossCell, scale: 1, orbRadius: Float(radius) / lens, cells: Float(atlas.columns), pearl: 0)
        guard let buffer = RenderEngine.shared.device.makeBuffer(bytes: instances, length: MemoryLayout<DomeInstance>.stride * instances.count) else { return nil }
        return image(width: width, height: height, scale: scale) { encoder in
            RenderEngine.shared.use(.dome, in: encoder)
            encoder.setVertexBuffer(buffer, offset: 0, index: 0)
            encoder.setVertexBytes(&u, length: MemoryLayout<DomeUniforms>.stride, index: 1)
            encoder.setFragmentBytes(&u, length: MemoryLayout<DomeUniforms>.stride, index: 0)
            encoder.setFragmentTexture(atlas.texture, index: 0)
            encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4, instanceCount: instances.count)
        }
    }
}

/// Alanlar oluşturulduktan sonra yalnızca okunur, bu yüzden iş parçacıkları arasında taşınabilir.
private struct FieldBatch: @unchecked Sendable {
    let fields: [ColorField]

    init(_ looks: [OrbLook], small: Bool = true) {
        var fields = [ColorField?](repeating: nil, count: looks.count)
        fields.withUnsafeMutableBufferPointer { buffer in
            let slots = Slots(base: buffer.baseAddress)
            DispatchQueue.concurrentPerform(iterations: looks.count) { slots.base![$0] = looks[$0].makeField(small: small) }
        }
        self.fields = fields.compactMap { $0 }
    }

    private struct Slots: @unchecked Sendable { let base: UnsafeMutablePointer<ColorField?>? }
}
