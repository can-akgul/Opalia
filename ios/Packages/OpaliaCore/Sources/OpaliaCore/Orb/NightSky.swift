import Foundation

/// Gece göğü: çapraz geçen Samanyolu, koyu toz damarları ve yıldızlar. Görsel dosyası yoktur.
public enum NightSky {
    public struct Star: Sendable {
        public enum Tint: Sendable { case warm, cool, white }
        /// 0…1 ekran oranı
        public let x: Double, y: Double
        public let radius: Double, opacity: Double
        public let tint: Tint
        public let isBright: Bool
    }

    private static let core: Float = 0.60

    /// Kuşağın ekseni, genişliğe oranla.
    private static func axis(_ v: Float) -> Float { 0.30 + 0.62 * step(-0.15, 1.15, v) + 0.05 * sin(v * 5) }

    private static func step(_ a: Float, _ b: Float, _ x: Float) -> Float {
        let t = max(0, min(1, (x - a) / (b - a)))
        return t * t * (3 - 2 * t)
    }

    private static let lattice: [Float] = {
        var state: UInt64 = 7
        return (0..<256 * 256).map { _ in
            state = state * 16_807 % 2_147_483_647
            return Float(Double(state) / 2_147_483_647)
        }
    }()

    /// RGBA, 8 bit.
    public static func milkyWay(width: Int, height: Int) -> [UInt8] {
        var out = [UInt8](repeating: 255, count: width * height * 4)
        var dither: UInt64 = 99
        lattice.withUnsafeBufferPointer { table in
            func noise(_ x: Float, _ y: Float) -> Float {
                let fx = x.rounded(.down), fy = y.rounded(.down), i = Int(fx), j = Int(fy)
                var u = x - fx, v = y - fy
                u *= u * (3 - 2 * u)
                v *= v * (3 - 2 * v)
                let a = i & 255, b = (i + 1) & 255, c = (j & 255) * 256, d = ((j + 1) & 255) * 256
                let top = table[c + a] + (table[c + b] - table[c + a]) * u
                let bottom = table[d + a] + (table[d + b] - table[d + a]) * u
                return top + (bottom - top) * v
            }
            func cloud(_ x: Float, _ y: Float, _ octaves: Int) -> Float {
                var x = x, y = y, sum: Float = 0, amplitude: Float = 0.5
                for _ in 0..<octaves {
                    sum += amplitude * noise(x, y)
                    (x, y) = (1.6 * x + 1.2 * y + 3.1, -1.2 * x + 1.6 * y + 9.7)
                    amplitude *= 0.5
                }
                return sum
            }
            func bell(_ d: Float, _ width: Float) -> Float { exp(-(d / width) * (d / width)) }

            var k = 0
            for row in 0..<height {
                let v = Float(row) / Float(height), Y = v * 3 * Float(height) / Float(width), heart = bell(v - core, 0.17)
                for column in 0..<width {
                    let u = Float(column) / Float(width), X = u * 3
                    let bend = cloud(X * 0.9, Y * 0.9, 3) - 0.45, d = (u - axis(v)) * 0.88 + bend * 0.20
                    let wide = bell(d, 0.34), band = bell(d, 0.13 + 0.05 * heart)
                    var color = SIMD3<Float>(3, 3, 4.5) + SIMD3(9, 8.4, 8.6) * wide
                    if band > 0.01 {
                        let mist = cloud(X * 2.6 + bend * 2, Y * 2.6, 6)
                        let lane = cloud(X * 2.1 + 40 + bend * 3, Y * 1.7 + 11, 6), fine = cloud(X * 7 + 5, Y * 7 + 80, 4)
                        let dust = step(0.44, 0.60, lane + 0.13 * bell(d + 0.02, 0.06) + (fine - 0.47) * 0.22)
                        let glow = band * (0.35 + 1.5 * step(0.26, 0.74, mist)) * (1 - 0.88 * dust)
                        let hot = glow * heart * step(0.38, 0.66, mist)
                        color += SIMD3(27, 22, 20) * glow + SIMD3(74, 37, 27) * hot
                        color += SIMD3(5, 1.5, -1.5) * (dust * band)
                    }
                    // Küçük gürültü renk basamaklarını gizler.
                    dither = dither * 16_807 % 2_147_483_647
                    let grain = Float(Double(dither) / 2_147_483_647) - 0.5
                    for c in 0..<3 { out[k + c] = UInt8(max(0, min(255, (color[c] + grain).rounded()))) }
                    k += 4
                }
            }
        }
        return out
    }

    public static func stars(width: Double, height: Double) -> [Star] {
        var random = SeededRandom(seed: 4211)
        return (0..<Int(width * height / 520)).map { _ in
            var x = random.unit()
            let y = random.unit()
            // Kuşağa yakın yerler daha kalabalık.
            if random.unit() < 0.35 { x = Double(axis(Float(y))) + (random.unit() + random.unit() - 1) * 0.26 }
            let magnitude = pow(random.unit(), 16), hue = random.unit()
            return Star(x: x, y: y, radius: 0.30 + magnitude * 0.75, opacity: 0.16 + 0.26 * random.unit() + magnitude * 0.58,
                        tint: hue < 0.12 ? .warm : hue < 0.34 ? .cool : .white, isBright: magnitude > 0.72)
        }
    }
}
