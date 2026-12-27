import Foundation

/// Ortam seslerini üretir. Döngünün başı ile sonu birbirine karıştırıldığı için ek yeri duyulmaz.
public enum AmbienceSynth {
    public static func loop(_ ambience: Ambience, sampleRate: Double, seconds: Double = 12) -> [Float] {
        let count = Int(sampleRate * seconds), fade = Int(sampleRate * 1.5)
        var generator = Generator(sampleRate: sampleRate)
        let raw = (0..<count + fade).map { generator.next(ambience, time: Double($0) / sampleRate) }
        return (0..<count).map { i in
            guard i < fade else { return raw[i] }
            let t = Float(i) / Float(fade)
            return raw[i] * t.squareRoot() + raw[count + i] * (1 - t).squareRoot()
        }
    }

    private struct Generator {
        let sampleRate: Double
        var random = SeededRandom(seed: 31)
        var low: Float = 0, lower: Float = 0, crackle: Float = 0, drop: Float = 0, dropPhase: Float = 0, dropStep: Float = 0

        init(sampleRate: Double) { self.sampleRate = sampleRate }

        mutating func next(_ ambience: Ambience, time: Double) -> Float {
            let white = Float(random.unit() * 2 - 1)
            func pole(_ hertz: Double) -> Float { Float(1 - exp(-2 * .pi * hertz / sampleRate)) }
            switch ambience {
            case .rain:
                low += (white - low) * pole(5200)
                lower += (low - lower) * pole(500)
                if random.unit() < 14 / sampleRate { drop = 0.16; dropStep = Float((900 + random.unit() * 1600) * 2 * .pi / sampleRate) }
                drop *= 1 - pole(28)
                dropPhase += dropStep
                return (low - lower) * 0.30 + sin(dropPhase) * drop
            case .ocean:
                let swell = Float(pow(0.5 + 0.5 * sin(time * 2 * .pi / 6), 2))
                low += (white - low) * pole(300 + 900 * Double(swell))
                return low * (0.22 + 0.75 * swell)
            case .forest:
                low += (white - low) * pole(420)
                let chirp = max(0, sin(time * 2 * .pi / 1.5)), pulse = max(0, sin(time * 2 * .pi * 17))
                let far = max(0, sin(time * 2 * .pi / 2 + 1.3)), beat = max(0, sin(time * 2 * .pi * 13))
                let near = Float(chirp * pulse * sin(time * 2 * .pi * 4300)) * 0.09
                return low * 0.22 + near + Float(far * beat * sin(time * 2 * .pi * 3600)) * 0.05
            case .fireplace:
                low += (white - low) * pole(240)
                if random.unit() < 7 / sampleRate { crackle = Float(0.25 + random.unit() * 0.65) }
                crackle *= 1 - pole(130)
                return low * 0.75 + white * crackle * 0.5
            }
        }
    }
}
