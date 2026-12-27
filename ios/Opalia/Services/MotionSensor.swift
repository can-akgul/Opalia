import CoreMotion
import simd

@MainActor
protocol MotionSensing: AnyObject {
    /// Telefonun duruşuna göre yumuşatılmış eğim, yaklaşık -1…1.
    var tilt: SIMD2<Float> { get }
    /// Yerçekiminin ekran uzayındaki yönü.
    var gravity: SIMD3<Float> { get }
    func start()
    func stop()
}

@MainActor
final class MotionSensor: MotionSensing {
    private(set) var tilt = SIMD2<Float>()
    private(set) var gravity = SIMD3<Float>(0, -1, 0)
    private let manager = CMMotionManager()
    /// Kullanıcının telefonu tuttuğu olağan açı; yavaşça güncellenir.
    private var rest: SIMD2<Float>?
    /// Ekranlar üst üste binerek açılıp kapanır; sensör son kullanan bırakınca durur.
    private var users = 0

    func start() {
        users += 1
        guard manager.isDeviceMotionAvailable, !manager.isDeviceMotionActive else { return }
        manager.deviceMotionUpdateInterval = 1 / 60
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let g = motion?.gravity else { return }
            MainActor.assumeIsolated { self?.update(SIMD3(Float(g.x), Float(g.y), Float(g.z))) }
        }
    }

    func stop() {
        users = max(0, users - 1)
        guard users == 0 else { return }
        manager.stopDeviceMotionUpdates()
        rest = nil
    }

    private func update(_ g: SIMD3<Float>) {
        gravity += (g - gravity) * 0.15
        let lean = SIMD2(g.x, g.z)
        let base = rest ?? lean
        rest = base + (lean - base) * 0.004
        tilt += (simd_clamp(lean - base, SIMD2(repeating: -0.8), SIMD2(repeating: 0.8)) - tilt) * 0.12
    }
}
