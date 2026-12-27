import Metal
import OpaliaCore
import simd

/// Bir kürenin o karedeki görünümü.
struct OrbFrame {
    enum Layer: Int32 { case full, paintOnly, glassOnly }

    struct Stream {
        var colorIndex: Int
        var width: Float
        var top: Float
        var bottom: Float
    }

    var colors: [HexColor] = []
    var texture: OrbTexture = .glass
    var layer: Layer = .full
    var level: Float = 1
    var time: Float = 0
    var slosh: Float = 0
    var opening: Float = 0
    var glow: Float = 0
    var tilt = SIMD2<Float>()
    var plume: ColorField.Plume?
    var stream: Stream?

    static let empty = OrbFrame(level: 0)
}

/// Küreyi verilen kodlayıcıya çizer. Kaydırma ızgarasını yalnızca değiştiğinde yükler.
@MainActor
final class OrbPainter {
    private let engine = RenderEngine.shared
    private var textures: [MTLTexture]
    private var current = 0
    /// Alan elde tutulur: bırakılsaydı aynı adrese yerleşen başka bir küre, öncekinin ızgarasıyla çizilebilirdi.
    private var uploaded: (field: ColorField, version: Int)?

    /// Canlı küre için 3: ekran kartı bir önceki ızgarayı okurken yenisi yazılabilir.
    init(buffering: Int = 1) {
        textures = (0..<buffering).map { _ in RenderEngine.shared.makeWarpTexture() }
    }

    /// `center` ve `radius` piksel cinsindendir; başlangıç noktası sol üsttür.
    func draw(_ frame: OrbFrame, field: ColorField, center: SIMD2<Double>, radius: Double, reach: Double = 1.02, in encoder: MTLRenderCommandEncoder) {
        guard radius > 1 else { return }
        if uploaded?.field !== field || uploaded?.version != field.version {
            current = (current + 1) % textures.count
            RenderEngine.upload(field.warp, to: textures[current])
            uploaded = (field, field.version)
        }

        var u = OrbUniforms()
        let swirl = field.swirl
        u.view = SIMD4(Float(reach), Float(reach), 0, 0)
        u.swirl = SIMD4(swirl.origin.x, swirl.origin.y, swirl.twist, swirl.rotation)
        u.center = swirl.center
        u.tilt = frame.tilt
        u.colorCount = Int32(min(frame.colors.count, ColorField.maxColors))
        withUnsafeMutableBytes(of: &u.colors) { raw in
            let colors = raw.bindMemory(to: SIMD3<Float>.self)
            for (i, color) in frame.colors.prefix(ColorField.maxColors).enumerated() { colors[i] = color.rgb }
        }
        withUnsafeMutableBytes(of: &u.origins) { raw in
            let origins = raw.bindMemory(to: SIMD2<Float>.self)
            for (i, origin) in ColorField.origins.enumerated() { origins[i] = origin }
        }
        withUnsafeMutableBytes(of: &u.offsets) { raw in
            let offsets = raw.bindMemory(to: Float.self)
            for (i, offset) in field.offsets.enumerated() { offsets[i] = offset }
        }
        u.plume = frame.plume.map { SIMD3(Float($0.index), $0.strength, $0.y) } ?? SIMD3(-1, 0, 0)
        u.stream = frame.stream.map { SIMD4(Float($0.colorIndex), $0.width, $0.top, $0.bottom) } ?? SIMD4(-1, 0, 0, 0)
        u.texture = Int32(frame.texture.rawValue)
        u.layer = frame.layer.rawValue
        u.level = frame.level
        u.time = frame.time
        u.slosh = frame.slosh
        u.opening = frame.opening
        u.glow = frame.glow
        u.pixel = Float(1 / radius)

        let half = radius * reach
        engine.use(.orb, in: encoder)
        encoder.setViewport(MTLViewport(originX: center.x - half, originY: center.y - half, width: half * 2, height: half * 2, znear: 0, zfar: 1))
        encoder.setVertexBytes(&u, length: MemoryLayout<OrbUniforms>.stride, index: 0)
        encoder.setFragmentBytes(&u, length: MemoryLayout<OrbUniforms>.stride, index: 0)
        encoder.setFragmentTexture(engine.noise, index: 0)
        encoder.setFragmentTexture(textures[current], index: 1)
        encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
    }
}

/// Bir iksir şişesinin o karedeki görünümü.
struct BottleFrame {
    var color: HexColor
    var shape: BottleShape
    var angle: Float = 0
    var isCorked = true
    var time: Float = 0
    var slosh: Float = 0
    var tilt = SIMD2<Float>()
    var samples: Int32 = 2

    /// Raftaki şişenin görüş alanı: yarı genişlik ve yarı yükseklik (şişe boyu yaklaşık 2 birim).
    static let shelfHalf = SIMD2<Float>(0.72, 1.06)

    /// Rafta eğilen şişe ortasından değil, tabanının kenarından devrilir. Merkezin kayması, şişe birimiyle (y aşağı).
    static func lean(_ shape: BottleShape, angle: Double) -> SIMD2<Double> {
        let base = 0.95
        let foot: Double = switch shape {
        case .round, .gourd: 0.30
        case .square: 0.36
        case .cone: 0.46
        }
        let pivot = (angle < 0 ? -foot : foot) * min(1, abs(angle) * 9)
        return SIMD2(pivot - pivot * cos(angle) + base * sin(angle), base - pivot * sin(angle) - base * cos(angle))
    }

    @MainActor
    func draw(center: SIMD2<Double>, half: SIMD2<Float>, unit: Double, in encoder: MTLRenderCommandEncoder) {
        var u = BottleUniforms()
        u.extent = half
        u.tilt = tilt
        u.color = color.rgb
        u.shape = Int32(shape.rawValue)
        u.samples = samples
        u.angle = angle
        u.corked = isCorked ? 1 : 0
        u.time = time
        u.slosh = slosh
        u.pixel = Float(1 / unit)
        u.fill = 0.24
        let size = SIMD2(Double(half.x), Double(half.y)) * unit
        RenderEngine.shared.use(.bottle, in: encoder)
        encoder.setViewport(MTLViewport(originX: center.x - size.x, originY: center.y - size.y, width: size.x * 2, height: size.y * 2, znear: 0, zfar: 1))
        encoder.setVertexBytes(&u, length: MemoryLayout<BottleUniforms>.stride, index: 0)
        encoder.setFragmentBytes(&u, length: MemoryLayout<BottleUniforms>.stride, index: 0)
        encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
    }
}
