import Metal
import OpaliaCore
import QuartzCore
import simd

/// Takvim yaprağının kıvrılarak tellerin üstünden arkaya dönüşü.
@MainActor
final class PageCurl {
    var onFirstFrame: (@MainActor () -> Void)?
    /// Yaprağın yüzey içindeki yeri, nokta cinsinden.
    var pageFrame = CGRect.zero

    private static let rows = 48
    private var page: MTLTexture?
    private var progress = 0.0
    private var motion: (from: Double, to: Double, start: CFTimeInterval, duration: Double, done: () -> Void)?

    func load(_ image: CGImage, progress: Double) -> Bool {
        page = RenderEngine.shared.makeTexture(from: image)
        self.progress = progress
        motion = nil
        return page != nil
    }

    func jump(to progress: Double) { self.progress = min(1, max(0, progress)) }

    func animate(to target: Double, duration: Double, done: @escaping () -> Void) {
        motion = (progress, target, CACurrentMediaTime(), max(0.01, duration * max(0.35, abs(target - progress))), done)
    }

    /// 0 yaprak önde asılı, 1 tamamen arkada.
    private func shape(height: Float) -> [CurlRow] {
        let bend: Float = Float(sin(Double.pi * progress)) * 150
        let lift: Float = Float(progress) * 352 - bend * 0.55
        let step: Float = height / Float(Self.rows)
        var point = SIMD2<Float>()
        return (0...Self.rows).map { row in
            let degrees: Float = lift + bend * Float(row) / Float(Self.rows)
            let angle: Float = degrees * .pi / 180
            let direction = SIMD2<Float>(cos(angle), sin(angle))
            defer { point += direction * step }
            return CurlRow(position: point, normal: SIMD2(-direction.y, direction.x))
        }
    }

    func render(_ frame: CanvasFrame, _ encoder: MTLRenderCommandEncoder) {
        guard let page else { return }
        var finished: (() -> Void)?
        if let motion {
            let t = min(1, (CACurrentMediaTime() - motion.start) / motion.duration), e = t < 0.5 ? 2 * t * t : 1 - pow(-2 * t + 2, 2) / 2
            progress = motion.from + (motion.to - motion.from) * e
            if t >= 1 { finished = motion.done }
        }
        var rows = shape(height: Float(pageFrame.height))
        var u = CurlUniforms(viewport: frame.viewport, origin: SIMD2(Float(pageFrame.minX), Float(pageFrame.minY)), size: SIMD2(Float(pageFrame.width), Float(pageFrame.height)),
                             distance: 1500, rows: Int32(Self.rows))
        frame.resetViewport(encoder)
        RenderEngine.shared.use(.curl, in: encoder)
        encoder.setVertexBytes(&rows, length: MemoryLayout<CurlRow>.stride * rows.count, index: 0)
        encoder.setVertexBytes(&u, length: MemoryLayout<CurlUniforms>.stride, index: 1)
        encoder.setFragmentBytes(&u, length: MemoryLayout<CurlUniforms>.stride, index: 0)
        encoder.setFragmentTexture(page, index: 0)
        encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: rows.count * 2)

        if let first = onFirstFrame {
            onFirstFrame = nil
            Task { first() }
        }
        if let finished {
            motion = nil
            finished()
        }
    }
}
