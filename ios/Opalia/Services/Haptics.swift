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
}

/// Dökerken akışla güçlenen sürekli titreşim, diğer anlarda kısa vuruşlar.
@MainActor
final class Haptics: HapticsPlaying {
    private let impact = UIImpactFeedbackGenerator(style: .soft)
    private let notice = UINotificationFeedbackGenerator()
    private var engine: CHHapticEngine?
    private var pour: CHHapticAdvancedPatternPlayer?

    func tap(_ strength: Double) { impact.impactOccurred(intensity: strength) }
    func success() { notice.notificationOccurred(.success) }
    func warning() { notice.notificationOccurred(.warning) }

    func startPour() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        do {
            if engine == nil {
                engine = try CHHapticEngine()
                engine?.isAutoShutdownEnabled = true
            }
            let event = CHHapticEvent(eventType: .hapticContinuous, parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.6),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.12),
            ], relativeTime: 0, duration: 30)
            pour = try engine?.makeAdvancedPlayer(with: CHHapticPattern(events: [event], parameters: []))
            try engine?.start()
            try pour?.start(atTime: CHHapticTimeImmediate)
            updatePour(0.3)
        } catch {
            pour = nil
        }
    }

    func updatePour(_ strength: Double) {
        let value = CHHapticDynamicParameter(parameterID: .hapticIntensityControl, value: Float(min(1, max(0, strength))), relativeTime: 0)
        try? pour?.sendParameters([value], atTime: CHHapticTimeImmediate)
    }

    func stopPour() {
        try? pour?.stop(atTime: CHHapticTimeImmediate)
        pour = nil
    }
}
