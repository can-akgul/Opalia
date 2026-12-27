import MetalKit
import SwiftUI

struct CanvasFrame {
    let size: CGSize
    let scale: Double
    let dt: Double
    let time: Double

    var viewport: SIMD2<Float> { SIMD2(Float(size.width), Float(size.height)) }

    /// Tüm yüzeyi kaplayan görüş alanına döner.
    func resetViewport(_ encoder: MTLRenderCommandEncoder) {
        encoder.setViewport(MTLViewport(originX: 0, originY: 0, width: size.width * scale, height: size.height * scale, znear: 0, zfar: 1))
    }
}

/// Saydam zeminli Metal yüzeyi. Her karede `render` çağrılır.
struct MetalCanvas: UIViewRepresentable {
    var isPaused = false
    var framesPerSecond = 60
    let render: @MainActor (CanvasFrame, MTLRenderCommandEncoder) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(render) }

    func makeUIView(context: Context) -> MTKView {
        let view = MTKView(frame: .zero, device: RenderEngine.shared.device)
        view.colorPixelFormat = RenderEngine.pixelFormat
        view.clearColor = MTLClearColorMake(0, 0, 0, 0)
        view.isOpaque = false
        view.backgroundColor = .clear
        view.isUserInteractionEnabled = false
        (view.layer as? CAMetalLayer)?.colorspace = CGColorSpace(name: CGColorSpace.sRGB)
        view.delegate = context.coordinator
        return view
    }

    func updateUIView(_ view: MTKView, context: Context) {
        context.coordinator.render = render
        view.isPaused = isPaused
        view.preferredFramesPerSecond = framesPerSecond
    }

    @MainActor
    final class Coordinator: NSObject, MTKViewDelegate {
        var render: @MainActor (CanvasFrame, MTLRenderCommandEncoder) -> Void
        private var last: CFTimeInterval?
        private var clock = 0.0

        init(_ render: @escaping @MainActor (CanvasFrame, MTLRenderCommandEncoder) -> Void) { self.render = render }

        func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

        func draw(in view: MTKView) {
            guard view.bounds.width > 1, let pass = view.currentRenderPassDescriptor, let drawable = view.currentDrawable,
                  let buffer = RenderEngine.shared.queue.makeCommandBuffer(), let encoder = buffer.makeRenderCommandEncoder(descriptor: pass) else { return }
            let now = CACurrentMediaTime(), dt = min(0.05, now - (last ?? now))
            last = now
            clock += dt
            render(CanvasFrame(size: view.bounds.size, scale: view.drawableSize.width / view.bounds.width, dt: dt, time: clock), encoder)
            encoder.endEncoding()
            buffer.present(drawable)
            buffer.commit()
        }
    }
}
