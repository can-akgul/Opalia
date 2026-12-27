import OpaliaCore
@testable import Opalia

/// Çalınan sesleri yazar, hoparlöre dokunmaz.
@MainActor
final class SoundSpy: SoundPlaying {
    enum Effect { case pop, drop, chime, rustle, tick, clink }

    var isEnabled = true
    private(set) var playingAmbience: Ambience?
    private(set) var effects: [Effect] = []
    private(set) var pourCount = 0, stirCount = 0
    private(set) var isPouring = false, isStirring = false

    func play(_ effect: SoundEffect) {
        let name: Effect = switch effect {
        case .pop: .pop
        case .drop: .drop
        case .chime: .chime
        case .rustle: .rustle
        case .tick: .tick
        case .clink: .clink
        }
        effects.append(name)
    }

    func startPour() { pourCount += 1; isPouring = true }
    func updatePour(level: Double) {}
    func stopPour() { isPouring = false }
    func startStir() { stirCount += 1; isStirring = true }
    func updateStir(energy: Double) {}
    func stopStir() { isStirring = false }
    func toggle(_ ambience: Ambience) { playingAmbience = playingAmbience == ambience ? nil : ambience }
    func stopAmbience() { playingAmbience = nil }
}

@MainActor
final class HapticsSpy: HapticsPlaying {
    private(set) var taps = 0, successes = 0, warnings = 0, ticks = 0
    private(set) var isPouring = false, isStirring = false

    func tap(_ strength: Double) { taps += 1 }
    func success() { successes += 1 }
    func warning() { warnings += 1 }
    func startPour() { isPouring = true }
    func updatePour(_ strength: Double) {}
    func stopPour() { isPouring = false }
    func startStir() { isStirring = true }
    func updateStir(_ strength: Double) {}
    func stopStir() { isStirring = false }
    func tick() { ticks += 1 }
}

/// Kıpırdamadan dik duran telefon.
@MainActor
final class MotionStub: MotionSensing {
    let tilt = SIMD2<Float>()
    let gravity = SIMD3<Float>(0, -1, 0)
    private(set) var users = 0

    func start() { users += 1 }
    func stop() { users -= 1 }
}
