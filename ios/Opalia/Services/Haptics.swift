import CoreHaptics
import UIKit

@MainActor
protocol HapticsPlaying: AnyObject {
    func tap(_ strength: Double)
    func success()
    func warning()
    func startPour()
    func updatePour(_ strength: Double)
    func stopPour()
    func startStir()
    func updateStir(_ strength: Double)
    func stopStir()
    /// Kürenin yerine oturduğu keskin "tık" ve küçük sekmesi.
    func tick()
}

/// Dökerken ve küreyi okşarken sürekli titreşim, diğer anlarda kısa vuruşlar.
@MainActor
final class Haptics: HapticsPlaying {
    private let impact = UIImpactFeedbackGenerator(style: .soft)
    private let notice = UINotificationFeedbackGenerator()
    private var engine: CHHapticEngine?
    private let rigid = UIImpactFeedbackGenerator(style: .rigid)
    private var pour: CHHapticAdvancedPatternPlayer?
    private var stir: CHHapticAdvancedPatternPlayer?

    func tap(_ strength: Double) { impact.impactOccurred(intensity: strength) }
    func success() { notice.notificationOccurred(.success) }
    func warning() { notice.notificationOccurred(.warning) }

    func startPour() {
        pour = continuous(intensity: 0.6, sharpness: 0.12)
        updatePour(0.3)
    }

    func updatePour(_ strength: Double) { set(strength, on: pour) }

    func stopPour() {
        try? pour?.stop(atTime: CHHapticTimeImmediate)
        pour = nil
    }

    func startStir() {
        stir = continuous(intensity: 0.42, sharpness: 0.04)
        updateStir(0)
    }

    func updateStir(_ strength: Double) { set(strength, on: stir) }

    func stopStir() {
        try? stir?.stop(atTime: CHHapticTimeImmediate)
        stir = nil
    }

    func tick() {
        let hits: [(time: TimeInterval, intensity: Float, sharpness: Float)] = [(0, 0.95, 0.9), (0.13, 0.4, 0.7)]
        let events = hits.map { hit in
            CHHapticEvent(eventType: .hapticTransient, parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: hit.intensity),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: hit.sharpness),
            ], relativeTime: hit.time)
        }
        do {
            guard let engine = runningEngine() else { return rigid.impactOccurred() }
            try engine.makePlayer(with: CHHapticPattern(events: events, parameters: [])).start(atTime: CHHapticTimeImmediate)
        } catch {
            rigid.impactOccurred()
        }
    }

    // MARK: Motor

    private func runningEngine() -> CHHapticEngine? {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return nil }
        do {
            if engine == nil {
                engine = try CHHapticEngine()
                engine?.isAutoShutdownEnabled = true
            }
            try engine?.start()
            return engine
        } catch {
            return nil
        }
    }

    /// Durdurulana kadar süren titreşim.
    private func continuous(intensity: Float, sharpness: Float) -> CHHapticAdvancedPatternPlayer? {
        let event = CHHapticEvent(eventType: .hapticContinuous, parameters: [
            CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
            CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness),
        ], relativeTime: 0, duration: 30)
        guard let engine = runningEngine(), let pattern = try? CHHapticPattern(events: [event], parameters: []),
              let player = try? engine.makeAdvancedPlayer(with: pattern) else { return nil }
        player.loopEnabled = true
        try? player.start(atTime: CHHapticTimeImmediate)
        return player
    }

    private func set(_ strength: Double, on player: CHHapticAdvancedPatternPlayer?) {
        let value = CHHapticDynamicParameter(parameterID: .hapticIntensityControl, value: Float(min(1, max(0, strength))), relativeTime: 0)
        try? player?.sendParameters([value], atTime: CHHapticTimeImmediate)
    }
}
