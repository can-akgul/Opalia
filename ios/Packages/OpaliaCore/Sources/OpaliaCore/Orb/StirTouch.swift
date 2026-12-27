import Foundation

/// Parmağın camda ne kadar canlı gezdiğini 0...1 arası yumuşak bir değere çevirir.
/// Ses, titreşim ve ışık aynı değeri izler; parmak durunca hepsi birlikte söner.
public struct StirTouch: Sendable {
    public private(set) var energy = 0.0
    private var travelled = 0.0

    /// Saniyede bu kadar yarıçap yol alan parmak tam güçtedir.
    private static let fullSpeed = 3.2

    public init() {}

    /// Kürenin yarıçapı cinsinden alınan yol.
    public mutating func move(_ distance: Double) { travelled += distance }

    public mutating func advance(by dt: Double) {
        guard dt > 0 else { return }
        let target = min(1, travelled / dt / Self.fullSpeed)
        travelled = 0
        energy += (target - energy) * (1 - exp(-dt * (target > energy ? 9 : 3)))
        if energy < 0.004 { energy = 0 }
    }
}
