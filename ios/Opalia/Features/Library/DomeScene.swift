import CoreGraphics
import Metal
import OpaliaCore
import simd

/// Fanustaki kürelerin çizimi ve dokunma hesabı.
@MainActor
final class DomeScene {
    var zoom = 1.0
    var isConstellation = false { didSet { physics.isConstellation = isConstellation } }
    var isTouching = false
    var onCollisions: (Int) -> Void = { _ in }
    var onLanding: () -> Void = {}

    private let motion: MotionSensing
    private var records: [DayRecord] = []
    private var physics = DomePhysics(count: 0)
    private var atlas: SnapshotStudio.Atlas?
    private var selected: Int?
    private var spin = SIMD2<Float>()
    private var size = CGSize.zero
    private var buffers: [MTLBuffer?] = [nil, nil, nil]
    private var bufferIndex = 0

    init(motion: MotionSensing) { self.motion = motion }

    func load(_ records: [DayRecord]) async {
        let next = await Task.detached(priority: .userInitiated) { PhysicsBox(value: DomePhysics(count: records.count)) }.value.value
        let atlas = records.isEmpty ? nil : await SnapshotStudio.shared.atlas(records.map(\.look), cellPixels: Int(max(48, min(260, next.radius * 1000))))
        guard !Task.isCancelled else { return }
        next.isConstellation = isConstellation
        self.records = records
        self.atlas = atlas
        physics = next
        selected = nil
    }

    private struct PhysicsBox: @unchecked Sendable { let value: DomePhysics }

    func shake() { physics.shake() }

    /// Yeni küreyi fanusun tepesinden bırakır.
    func drop(_ day: DayKey) {
        guard let index = records.firstIndex(where: { $0.day == day }) else { return }
        physics.gravity = motion.gravity
        physics.drop(index)
        selected = index
    }

    func drag(by delta: CGSize) { spin = SIMD2(Float(delta.width), Float(delta.height)) * 0.0075 }

    // MARK: Yerleşim

    /// SwiftUI'daki cam ve kaide aynı ölçüyü kullanır.
    static func geometry(in size: CGSize, zoom: Double) -> (center: CGPoint, radius: Double) {
        let radius = min(Double(size.width) * 0.46, Double(size.height) / DomeFurniture.totalHeight)
        let top = (Double(size.height) - radius * DomeFurniture.totalHeight) / 2
        return (CGPoint(x: size.width / 2, y: top + radius * 1.04), radius * zoom)
    }

    private func project(_ p: SIMD3<Float>) -> (point: CGPoint, scale: Double) {
        let (center, radius) = Self.geometry(in: size, zoom: zoom), s = 3.6 / (3.6 - Double(p.z))
        return (CGPoint(x: center.x + CGFloat(Double(p.x) * s * radius), y: center.y - CGFloat(Double(p.y) * s * radius)), s * radius)
    }

    /// En öndeki küre seçilir.
    func pick(at point: CGPoint) -> DayRecord? {
        let hit = physics.positions.indices.sorted { physics.positions[$0].z > physics.positions[$1].z }.first { index in
            let at = project(physics.positions[index])
            return hypot(at.point.x - point.x, at.point.y - point.y) < Double(physics.radius) * at.scale * 1.1
        }
        guard let hit else { return nil }
        selected = hit
        return records[hit]
    }

    // MARK: Kare

    func render(_ frame: CanvasFrame, _ encoder: MTLRenderCommandEncoder) {
        size = frame.size
        guard let atlas, physics.count > 0 else { return }
        if isConstellation, !isTouching, abs(spin.x) < 0.002 { spin.x = 0.002 }
        physics.rotate(yaw: spin.x, pitch: spin.y)
        spin *= isTouching ? 0.5 : 0.94
        physics.gravity = motion.gravity
        let hits = physics.advance()
        if hits > 0 { onCollisions(hits) }
        if physics.hasLanded { onLanding() }

        let shrink = 1 - physics.alignment * (physics.count > 90 ? 0.52 : 0.35), layout = Self.geometry(in: size, zoom: zoom)
        var u = DomeUniforms(viewport: frame.viewport, center: SIMD2(Float(layout.center.x), Float(layout.center.y)), glossCell: atlas.glossCell,
                             scale: Float(layout.radius), orbRadius: physics.radius * shrink, cells: Float(atlas.columns))
        frame.resetViewport(encoder)
        drawConstellation(&u, encoder)

        // Arkadan öne sıralı çizilir.
        let order = physics.positions.indices.sorted { physics.positions[$0].z < physics.positions[$1].z }
        let length = MemoryLayout<DomeInstance>.stride * physics.count
        bufferIndex = (bufferIndex + 1) % buffers.count
        if (buffers[bufferIndex]?.length ?? 0) < length { buffers[bufferIndex] = RenderEngine.shared.device.makeBuffer(length: length, options: .storageModeShared) }
        guard let buffer = buffers[bufferIndex] else { return }
        let instances = buffer.contents().bindMemory(to: DomeInstance.self, capacity: physics.count)
        for (slot, index) in order.enumerated() {
            instances[slot] = DomeInstance(position: physics.positions[index], roll: physics.rolls[index], cell: atlas.cell(index), selected: index == selected ? 1 : 0, pad: 0)
        }
        RenderEngine.shared.use(.dome, in: encoder)
        encoder.setVertexBuffer(buffer, offset: 0, index: 0)
        encoder.setVertexBytes(&u, length: MemoryLayout<DomeUniforms>.stride, index: 1)
        encoder.setFragmentBytes(&u, length: MemoryLayout<DomeUniforms>.stride, index: 0)
        encoder.setFragmentTexture(atlas.texture, index: 0)
        encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4, instanceCount: physics.count)
    }

    /// Ardışık günleri ince çizgiyle bağlar.
    private func drawConstellation(_ u: inout DomeUniforms, _ encoder: MTLRenderCommandEncoder) {
        guard physics.alignment > 0.05, physics.count > 1 else { return }
        var points: [SIMD4<Float>] = []
        for i in 1..<physics.count where records[i].day == records[i - 1].day + 1 {
            points.append(SIMD4(physics.positions[i - 1], physics.alignment))
            points.append(SIMD4(physics.positions[i], physics.alignment))
        }
        guard !points.isEmpty, let buffer = RenderEngine.shared.device.makeBuffer(bytes: points, length: MemoryLayout<SIMD4<Float>>.stride * points.count) else { return }
        RenderEngine.shared.use(.constellation, in: encoder)
        encoder.setVertexBuffer(buffer, offset: 0, index: 0)
        encoder.setVertexBytes(&u, length: MemoryLayout<DomeUniforms>.stride, index: 1)
        encoder.drawPrimitives(type: .line, vertexStart: 0, vertexCount: points.count)
    }
}
