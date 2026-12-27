import Foundation

/// Küreyi okşarken duyulan iki döngü: ıslak camın uğultusu ve sıvının hışırtısı.
public enum GlassSynth {
    /// Her tını döngüye tam sayıda sığar; ek yeri duyulmaz. Yakın çiftler yavaşça dalgalanır.
    public static func hum(sampleRate: Double, seconds: Double = 4) -> [Float] {
        let tones: [(pitch: Double, level: Double)] = [
            (293.5, 0.30), (294.0, 0.26), (587.25, 0.11), (588.0, 0.10), (881.0, 0.045), (882.0, 0.04), (1571.5, 0.014),
        ]
        let steps = tones.map { 2 * Double.pi * ($0.pitch * seconds).rounded() / (sampleRate * seconds) }
        return (0..<Int(sampleRate * seconds)).map { i in
            var sum = 0.0
            for (tone, step) in zip(tones, steps) { sum += sin(step * Double(i)) * tone.level }
            return Float(sum)
        }
    }

    /// Alçak ve düzensiz dalgalanan gürültü. Baş ve son birbirine karışır.
    public static func wash(sampleRate: Double, seconds: Double = 5) -> [Float] {
        let count = Int(sampleRate * seconds), fade = Int(sampleRate * 0.6)
        var random = SeededRandom(seed: 77), low: Float = 0, lower: Float = 0
        let near = Float(1 - exp(-2 * .pi * 1500 / sampleRate)), far = Float(1 - exp(-2 * .pi * 180 / sampleRate))
        let raw = (0..<count + fade).map { i -> Float in
            let white = Float(random.unit() * 2 - 1), time = Double(i) / sampleRate
            low += (white - low) * near
            lower += (low - lower) * far
            let lap = 0.62 + 0.24 * sin(time * 7.1) + 0.14 * sin(time * 11.7 + 1.3)
            return (low - lower) * Float(lap) * 1.6
        }
        return (0..<count).map { i in
            guard i < fade else { return raw[i] }
            let t = Float(i) / Float(fade)
            return raw[i] * t.squareRoot() + raw[count + i] * (1 - t).squareRoot()
        }
    }
}
