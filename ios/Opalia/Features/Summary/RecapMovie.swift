import AVFoundation
import OpaliaCore
import SwiftUI

/// Kürelerin sırayla fanusa düştüğü, başı ile sonu birleşen kısa dikey video. Ekranda oynayan fizikle aynıdır.
@MainActor
final class RecapMovie {
    enum Failure: Error { case rendering, writing }

    static let size = CGSize(width: 360, height: 640), scale: CGFloat = 3
    private static let fps = 30
    /// Fanusun merkezi ve yarıçapı, nokta.
    static let dome = (center: CGPoint(x: 180, y: 338), radius: 158.0)

    private let renderer: ShareRenderer
    private let engine = RenderEngine.shared

    init(renderer: ShareRenderer) { self.renderer = renderer }

    /// Kürelerin düşme, dinlenme ve boş fanusa dönme süreleri, saniye.
    private func timing(count: Int) -> (fall: Double, rest: Double, fade: Double) { (min(6, 2.5 + Double(count) * 0.05), 2.4, 0.7) }

    func make(_ summary: PeriodSummary, progress: (Double) -> Void) async throws -> URL {
        let looks = summary.looks, width = Int(Self.size.width * Self.scale), height = Int(Self.size.height * Self.scale)
        let physics = DomePhysics(count: looks.count, startsEmpty: true)
        let pixels = Double(physics.radius) * Self.dome.radius * Double(Self.scale)
        guard let atlas = await SnapshotStudio.shared.atlas(looks, cellPixels: max(32, Int(pixels * 2.8))) else { throw Failure.rendering }
        let sky = await renderer.sky(Self.size, scale: Self.scale)
        guard let back = layer(MovieBack(summary: summary, sky: sky), isOpaque: true), let front = layer(MovieFront(period: summary.period), isOpaque: false),
              let target = engine.makeTarget(width: width, height: height),
              let instances = engine.device.makeBuffer(length: MemoryLayout<DomeInstance>.stride * max(1, looks.count), options: .storageModeShared) else { throw Failure.rendering }

        let url = ShareFolder.url("\(Brand.name) \(summary.period)", .mpeg4Movie)
        try? FileManager.default.removeItem(at: url)
        let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: width, AVVideoHeightKey: height,
            AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 12_000_000, AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel],
        ])
        input.expectsMediaDataInRealTime = false
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA, kCVPixelBufferWidthKey as String: width, kCVPixelBufferHeightKey as String: height,
        ])
        writer.add(input)
        guard writer.startWriting() else { throw writer.error ?? Failure.writing }
        writer.startSession(atSourceTime: .zero)

        let timing = timing(count: looks.count), total = timing.fall + timing.rest + timing.fade, frames = Int(total * Double(Self.fps))
        do {
            for frame in 0..<frames {
                try Task.checkCancellation()
                let time = Double(frame) / Double(Self.fps)
                for _ in 0..<2 {
                    // İlk küreler teker teker, sonrakiler hızlanarak düşer.
                    physics.release(upTo: Int((Double(looks.count) * pow(min(1, time / timing.fall), 1.5)).rounded(.up)))
                    physics.rotate(yaw: 0.0028, pitch: 0)
                    physics.advance()
                }
                let fade = Float(max(0, (time - timing.fall - timing.rest) / timing.fade))
                let drawn = await engine.draw(into: target) { encoder in
                    engine.draw(back, in: encoder)
                    drawOrbs(physics, atlas, instances, encoder)
                    if fade > 0 { engine.draw(back, opacity: min(1, fade), in: encoder) }
                    engine.draw(front, in: encoder)
                }
                guard drawn else { throw Failure.rendering }
                while !input.isReadyForMoreMediaData {
                    guard writer.status == .writing else { throw writer.error ?? Failure.writing }
                    try await Task.sleep(for: .milliseconds(4))
                }
                guard append(target, to: adaptor, at: CMTime(value: Int64(frame), timescale: Int32(Self.fps))) else { throw writer.error ?? Failure.writing }
                progress(Double(frame + 1) / Double(frames))
            }
        } catch {
            writer.cancelWriting()
            throw error
        }
        input.markAsFinished()
        await writer.finishWriting()
        guard writer.status == .completed else { throw writer.error ?? Failure.writing }
        return url
    }

    private func layer(_ view: some View, isOpaque: Bool) -> MTLTexture? {
        renderer.flatten(view, scale: Self.scale, isOpaque: isOpaque)?.cgImage.flatMap(engine.makeTexture(from:))
    }

    private func drawOrbs(_ physics: DomePhysics, _ atlas: SnapshotStudio.Atlas, _ buffer: MTLBuffer, _ encoder: MTLRenderCommandEncoder) {
        let count = physics.released
        guard count > 0 else { return }
        let instances = buffer.contents().bindMemory(to: DomeInstance.self, capacity: count)
        let order = (0..<count).sorted { physics.positions[$0].z < physics.positions[$1].z }
        for (slot, index) in order.enumerated() {
            var orb = DomeInstance()
            orb.position = physics.positions[index]
            orb.roll = physics.rolls[index]
            orb.cell = atlas.cell(index)
            instances[slot] = orb
        }
        var u = DomeUniforms(viewport: SIMD2(Float(Self.size.width), Float(Self.size.height)), center: SIMD2(Float(Self.dome.center.x), Float(Self.dome.center.y)),
                             glossCell: atlas.glossCell, scale: Float(Self.dome.radius), orbRadius: physics.radius, cells: Float(atlas.columns), pearl: 1)
        engine.use(.dome, in: encoder)
        encoder.setVertexBuffer(buffer, offset: 0, index: 0)
        encoder.setVertexBytes(&u, length: MemoryLayout<DomeUniforms>.stride, index: 1)
        encoder.setFragmentBytes(&u, length: MemoryLayout<DomeUniforms>.stride, index: 0)
        encoder.setFragmentTexture(atlas.texture, index: 0)
        encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4, instanceCount: count)
    }

    private func append(_ texture: MTLTexture, to adaptor: AVAssetWriterInputPixelBufferAdaptor, at time: CMTime) -> Bool {
        var buffer: CVPixelBuffer?
        guard let pool = adaptor.pixelBufferPool, CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer) == kCVReturnSuccess, let buffer else { return false }
        CVPixelBufferLockBaseAddress(buffer, [])
        defer { CVPixelBufferUnlockBaseAddress(buffer, []) }
        guard let base = CVPixelBufferGetBaseAddress(buffer) else { return false }
        texture.getBytes(base, bytesPerRow: CVPixelBufferGetBytesPerRow(buffer), from: MTLRegionMake2D(0, 0, texture.width, texture.height), mipmapLevel: 0)
        return adaptor.append(buffer, withPresentationTime: time)
    }
}

/// Kürelerin arkasında kalan her şey.
private struct MovieBack: View {
    let summary: PeriodSummary
    let sky: UIImage?

    var body: some View {
        ZStack {
            SkyBackdrop(sky: sky)
            VStack(spacing: 2) {
                Text(verbatim: summary.period).font(.rounded(summary.kind == .year ? 50 : 34, .heavy)).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.6)
                Text(summary.title).font(.rounded(16, .semibold)).foregroundStyle(Color.muted)
            }
            .position(x: 180, y: 108)
            Ellipse().fill(.black.opacity(0.5)).frame(width: RecapMovie.dome.radius * 1.9, height: RecapMovie.dome.radius * 0.2).blur(radius: 12)
                .position(x: RecapMovie.dome.center.x, y: RecapMovie.dome.center.y + RecapMovie.dome.radius * 1.34)
            MovieFurniture(part: .baseBack)
            MovieFurniture(part: .glassBack)
        }
        .frame(width: RecapMovie.size.width, height: RecapMovie.size.height)
    }
}

/// Kürelerin önündeki cam, kaide ve plaka.
private struct MovieFront: View {
    let period: String

    var body: some View {
        ZStack {
            MovieFurniture(part: .glassFront)
            MovieFurniture(part: .baseFront)
            Text(verbatim: period)
                .font(.rounded(RecapMovie.dome.radius * 0.073, .heavy))
                .foregroundStyle(Color(HexColor(0x3A2407)))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(width: RecapMovie.dome.radius * 0.46)
                .position(x: RecapMovie.dome.center.x, y: RecapMovie.dome.center.y + RecapMovie.dome.radius * DomeFurniture.plaqueY)
            Text(verbatim: Brand.name).font(.rounded(15, .bold)).foregroundStyle(Color.muted).position(x: 180, y: 588)
        }
        .frame(width: RecapMovie.size.width, height: RecapMovie.size.height)
    }
}

private struct MovieFurniture: View {
    let part: FurniturePart

    var body: some View {
        let (half, center) = DomeFurniture.frame(part), dome = RecapMovie.dome
        Image(uiImage: SnapshotStudio.shared.dome(part, radius: dome.radius, scale: RecapMovie.scale))
            .resizable()
            .frame(width: dome.radius * Double(half.x) * 2, height: dome.radius * Double(half.y) * 2)
            .position(x: dome.center.x, y: dome.center.y - dome.radius * Double(center.y))
    }
}
