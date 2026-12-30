import CoreGraphics
import Metal
import OpaliaCore
import simd

/// Fanustaki kürelerin çizimi ve dokunma hesabı.
@MainActor
final class DomeScene {
    var isConstellation = false { didSet { physics.isConstellation = isConstellation } }
    var isTouching = false
    var onCollisions: (Int) -> Void = { _ in }
    var onCameraMove: (DomeCamera) -> Void = { _ in }
    var isCalm = false
    var onLanding: () -> Void = {}

    private let motion: MotionSensing
    private var records: [DayRecord] = []
    private var physics = DomePhysics(count: 0)
    private var atlas: SnapshotStudio.Atlas?
    private var camera = DomeCamera()
    private var selected: Int?
    /// Yaklaşılan küre kendi çözünürlüğünde, canlı çizilir.
    private let closeUp = OrbPainter(buffering: 3)
    private var closeUpField: ColorField?
    private var arrival = 0.0
    private var opacities: [Float] = []
    private var spin = SIMD2<Float>()
    private var size = CGSize.zero
    private var buffers: [MTLBuffer?] = [nil, nil, nil]
    private var bufferIndex = 0

    init(motion: MotionSensing) { self.motion = motion }

    func load(_ records: [DayRecord]) async {
        let next = await Task.detached(priority: .userInitiated) { PhysicsBox(value: DomePhysics(count: records.count)) }.value.value
        let atlas = records.isEmpty ? nil : await SnapshotStudio.shared.atlas(records.map(\.look), cellPixels: Int(max(64, min(320, next.radius * 1600))))
        guard !Task.isCancelled else { return }
        next.isConstellation = isConstellation
        self.records = records
        self.atlas = atlas
        physics = next
        opacities = [Float](repeating: 1, count: records.count)
        selected = nil
        closeUpField = nil
        camera.reset()
        // Boş fanusta çizim durur; kamera beklemeden döner.
        if records.isEmpty {
            camera = DomeCamera()
            onCameraMove(camera)
        }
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

    /// Yakınken aynı parmak hareketi daha az döndürür.
    func drag(by delta: CGSize) {
        camera.unlock()
        spin = SIMD2(Float(delta.width), Float(delta.height)) * (0.0075 / Float(max(1, camera.zoom)))
    }

    // MARK: Kamera

    /// Küreye uçar; küre öne döner ve önü açılır.
    func approach(_ day: DayKey) {
        guard let index = records.firstIndex(where: { $0.day == day }) else { return }
        if selected != index || closeUpField == nil {
            closeUpField = records[index].look.makeField(small: true)
            arrival = 0
        }
        selected = index
        spin = SIMD2()
        camera.lock(orbRadius: Double(drawnRadius))
    }

    func leave() {
        selected = nil
        closeUpField = nil
        camera.reset()
    }

    func zoom(by factor: Double, around point: CGPoint? = nil) {
        let layout = Self.geometry(in: size)
        guard layout.radius > 0 else { return }
        let anchor = point.map { SIMD2(Double($0.x - layout.center.x), Double($0.y - layout.center.y)) / layout.radius } ?? SIMD2()
        camera.zoom(by: factor, around: anchor, isImmediate: point != nil)
    }

    // MARK: Yerleşim

    /// SwiftUI'daki cam ve kaide aynı ölçüyü kullanır.
    static func geometry(in size: CGSize) -> (center: CGPoint, radius: Double) {
        let radius = min(Double(size.width) * 0.46, Double(size.height) / DomeFurniture.totalHeight)
        let top = (Double(size.height) - radius * DomeFurniture.totalHeight) / 2
        return (CGPoint(x: size.width / 2, y: top + radius * 1.04), radius)
    }

    private func project(_ p: SIMD3<Float>) -> (point: CGPoint, scale: Double) {
        let (center, radius) = Self.geometry(in: size), seen = camera.place(p)
        return (CGPoint(x: Double(center.x) + seen.point.x * radius, y: Double(center.y) + seen.point.y * radius), seen.scale * radius)
    }

    /// Takımyıldızında küreler küçülür, aralarındaki çizgiler görünür.
    private var drawnRadius: Float { physics.radius * (1 - physics.alignment * (physics.count > 90 ? 0.52 : 0.35)) }

    /// En öndeki küre seçilir; saydamlaşanların arkasındakine dokunulabilir.
    func pick(at point: CGPoint) -> DayRecord? {
        let hit = physics.positions.indices.sorted { physics.positions[$0].z > physics.positions[$1].z }.first { index in
            guard opacities[index] > 0.5 else { return false }
            let at = project(physics.positions[index])
            return hypot(at.point.x - point.x, at.point.y - point.y) < max(Double(drawnRadius) * at.scale * 1.1, 14)
        }
        return hit.map { records[$0] }
    }

    // MARK: Kare

    func render(_ frame: CanvasFrame, _ encoder: MTLRenderCommandEncoder) {
        size = frame.size
        guard let atlas, physics.count > 0 else { return }
        if isConstellation, !isTouching, !camera.isClose, abs(spin.x) < 0.002 { spin.x = 0.002 }
        let turn = selected.map { camera.turn(toFace: physics.positions[$0], dt: frame.dt, isInstant: isCalm) } ?? 0
        physics.rotate(yaw: spin.x + turn, pitch: spin.y)
        spin *= isTouching ? 0.5 : 0.94
        physics.gravity = motion.gravity
        let hits = physics.advance()
        if hits > 0 { onCollisions(hits) }
        if physics.hasLanded { onLanding() }

        let focus = selected.map { physics.positions[$0] }, before = camera
        camera.advance(by: frame.dt, focus: focus, isInstant: isCalm)
        if camera != before { onCameraMove(camera) }
        advanceCloseUp(focus, dt: frame.dt)

        let orbRadius = drawnRadius, layout = Self.geometry(in: size)
        let center = SIMD2(Double(layout.center.x), Double(layout.center.y)) + camera.offset * layout.radius
        var u = DomeUniforms(viewport: frame.viewport, center: SIMD2<Float>(center), glossCell: atlas.glossCell,
                             scale: Float(layout.radius * camera.zoom), orbRadius: orbRadius, cells: Float(atlas.columns), pearl: 1)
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
            let isSelected = index == selected
            // Yaklaşılan küre doğrulur; canlı hali aynı açıda devralır.
            let roll = isSelected ? physics.rolls[index].remainder(dividingBy: 2 * Float.pi) * Float(1 - arrival) : physics.rolls[index]
            instances[slot] = DomeInstance(position: physics.positions[index], roll: roll, cell: atlas.cell(index), selected: isSelected ? 1 : 0, veil: 1 - opacities[index])
        }
        RenderEngine.shared.use(.dome, in: encoder)
        encoder.setVertexBuffer(buffer, offset: 0, index: 0)
        encoder.setVertexBytes(&u, length: MemoryLayout<DomeUniforms>.stride, index: 1)
        encoder.setFragmentBytes(&u, length: MemoryLayout<DomeUniforms>.stride, index: 0)
        encoder.setFragmentTexture(atlas.texture, index: 0)
        encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4, instanceCount: physics.count)
        drawCloseUp(frame, encoder)
    }

    private func advanceCloseUp(_ focus: SIMD3<Float>?, dt: Double) {
        let ease = isCalm ? 1 : 1 - exp(-dt * 6)
        arrival += ((camera.isLocked ? 1 : 0) - arrival) * ease
        let radius = drawnRadius
        for index in opacities.indices {
            let target: Float = index == selected ? 1 : focus.map { camera.opacity(of: physics.positions[index], inFrontOf: $0, radius: radius) } ?? 1
            opacities[index] += (target - opacities[index]) * Float(ease)
        }
    }

    private func drawCloseUp(_ frame: CanvasFrame, _ encoder: MTLRenderCommandEncoder) {
        guard arrival > 0.94, let selected, let field = closeUpField else { return }
        let look = records[selected].look, at = project(physics.positions[selected])
        var orb = OrbFrame(colors: look.mix.map(\.color), texture: look.texture)
        orb.time = isCalm ? 0 : Float(frame.time.truncatingRemainder(dividingBy: 3600))
        orb.tilt = isCalm ? SIMD2() : motion.tilt
        let radius = Double(drawnRadius) * 1.18 * at.scale
        closeUp.draw(orb, field: field, center: SIMD2(Double(at.point.x), Double(at.point.y)) * frame.scale, radius: radius * frame.scale, in: encoder)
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
