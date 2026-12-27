import Foundation

/// Kürenin renk alanı.
///
/// Her rengin bir "skor" yüzeyi vardır; bir noktada skoru en yüksek renk görünür. `solve`
/// renk başına bir kaydırma bularak görünen alanı istenen orana eşitler. Parmak yalnızca
/// kaydırma ızgarasını oynatır. Bu yüzden renkler hiçbir zaman ortalanıp çamurlaşmaz.
public final class ColorField {
    public static let grid = 72
    public static let packedGrid = 24
    public static let extent: Float = 1.08
    public static let maxColors = 6

    /// Renk skorlarının gürültü üzerindeki başlangıç noktaları; shader'daki tabloyla aynıdır.
    public static let origins: [SIMD2<Float>] = [
        SIMD2(0, 0), SIMD2(0.37, 0.61), SIMD2(0.71, 0.23), SIMD2(0.13, 0.83), SIMD2(0.59, 0.41), SIMD2(0.89, 0.09),
    ]

    /// Tohumdan türeyen sarmal biçimi.
    public struct Swirl: Hashable, Sendable {
        public let origin: SIMD2<Float>
        public let twist: Float
        public let center: SIMD2<Float>
        public let rotation: Float

        public init(seed: UInt32) {
            var random = SeededRandom(seed: seed &* 2_654_435_761)
            origin = SIMD2(Float(random.unit()), Float(random.unit()))
            let side: Double = random.unit() < 0.5 ? -1 : 1
            twist = Float(side * (1.7 + random.unit() * 1.5))
            center = SIMD2(Float((random.unit() - 0.5) * 0.4), Float((random.unit() - 0.5) * 0.4))
            rotation = Float(random.unit() * 6.283)
        }
    }

    /// Döküm sırasında yeni rengin aktığı bölge.
    public struct Plume: Hashable, Sendable {
        public var index: Int
        public var strength: Float
        public var y: Float

        func boost(at p: SIMD2<Float>) -> Float {
            let dy = p.y - y, width = 0.13 + max(0, -dy) * 0.22
            return strength * 0.55 * exp(-(p.x * p.x) / (width * width)) * exp(-(dy * dy) / 0.55)
        }
    }

    public struct Snapshot {
        let warp: [SIMD2<Float>]
        let isTouched: Bool
        let packed: Data?
    }

    public let swirl: Swirl
    public private(set) var warp: [SIMD2<Float>]
    public private(set) var offsets = [Float](repeating: 0, count: maxColors)
    public private(set) var isTouched = false
    /// Izgaranın bilinen paketi. Yeniden örnekleme deseni her seferinde biraz yumuşatır;
    /// karıştırılmamış bir küre tekrar kaydedilirken aynı baytlar yazılır.
    private var packed: Data?
    /// Izgara her değiştiğinde artar; çizici dokuyu yalnızca o zaman yeniler.
    public private(set) var version = 0

    public init(seed: UInt32, packedWarp: Data? = nil) {
        swirl = Swirl(seed: seed)
        warp = Self.lens
        if let packedWarp { unpack(packedWarp) }
    }

    // MARK: Izgara

    /// Cam küre merceği: ortası hafif büyük görünür.
    private static let lens: [SIMD2<Float>] = (0..<grid * grid).map { k in
        let p = position(k % grid, k / grid, of: grid)
        return p * (0.66 + 0.34 * (p * p).sum())
    }

    @inline(__always)
    private static func position(_ i: Int, _ j: Int, of count: Int) -> SIMD2<Float> {
        let last = Float(count - 1)
        return SIMD2(Float(i) / last * 2 - 1, Float(j) / last * 2 - 1) * extent
    }

    @inline(__always)
    private static func sample(_ grid: UnsafeBufferPointer<SIMD2<Float>>, count: Int, at p: SIMD2<Float>) -> SIMD2<Float> {
        let last = Float(count - 1)
        let g = min(last - 0.001, max(0, (p.x / extent + 1) / 2 * last))
        let h = min(last - 0.001, max(0, (p.y / extent + 1) / 2 * last))
        let i = Int(g), j = Int(h), fx = g - Float(i), fy = h - Float(j), k = j * count + i
        let top = grid[k] * (1 - fx) + grid[k + 1] * fx
        let bottom = grid[k + count] * (1 - fx) + grid[k + count + 1] * fx
        return top * (1 - fy) + bottom * fy
    }

    public func reset() {
        warp = Self.lens
        isTouched = false
        packed = nil
        version += 1
    }

    /// Sıvıyı `point` çevresinde `delta` kadar iter.
    public func push(at point: SIMD2<Float>, by delta: SIMD2<Float>, radius: Float = 0.36) {
        let length = (delta * delta).sum().squareRoot()
        guard length >= 1e-5 else { return }
        let steps = min(6, Int((length / 0.07).rounded(.up))), step = delta / Float(steps)
        let count = Self.grid

        for n in 0..<steps {
            let center = point + step * Float(n)
            var next = warp
            warp.withUnsafeBufferPointer { old in
                next.withUnsafeMutableBufferPointer { new in
                    for j in 0..<count {
                        for i in 0..<count {
                            let p = Self.position(i, j, of: count), d = p - center
                            let distance = (d * d).sum() / (radius * radius)
                            if distance > 5 { continue }
                            var v = step * (exp(-distance * 1.5) * 0.92)
                            // Cam çeperinde akış içeri taşmaz, kenar boyunca döner.
                            let r2 = (p * p).sum()
                            if r2 > 0.35 {
                                v -= p * ((v * p).sum() / r2 * min(1, (r2 - 0.35) / 0.6))
                            }
                            new[j * count + i] = Self.sample(old, count: count, at: p - v)
                        }
                    }
                }
            }
            warp = next
        }
        isTouched = true
        packed = nil
        version += 1
    }

    // MARK: Oran çözümü

    /// `ratios` toplamı 1 olmalıdır. Sonuç `offsets` içine yazılır.
    public func solve(_ ratios: [Double], level: Float = 1, plume: Plume? = nil, iterations: Int = 8, fromScratch: Bool = false, samples: Int = 40) {
        let n = min(ratios.count, Self.maxColors)
        guard n > 0 else { return }
        if fromScratch { offsets = [Float](repeating: 0, count: Self.maxColors) }

        let top = level * 2.04 - 1.02
        let twist = swirl
        var scores = [Float]()
        scores.reserveCapacity(samples * samples * n)
        warp.withUnsafeBufferPointer { warp in
            NoiseMap.values.withUnsafeBufferPointer { noise in
                for j in 0..<samples {
                    for i in 0..<samples {
                        let p = SIMD2((Float(i) + 0.5) / Float(samples) * 2 - 1, (Float(j) + 0.5) / Float(samples) * 2 - 1)
                        if (p * p).sum() > 0.99 || p.y > top { continue }
                        // Shader'daki pattern() ile aynı formül.
                        var q = Self.sample(warp, count: Self.grid, at: p) - twist.center
                        let angle = twist.rotation + twist.twist * exp(-(q * q).sum() * 1.7), c = cos(angle), s = sin(angle)
                        q = SIMD2(c * q.x - s * q.y, s * q.x + c * q.y)
                        let wx = NoiseMap.sample(noise, q.x * 0.16 + twist.origin.y, q.y * 0.16 + twist.origin.x) - 0.5
                        let wy = NoiseMap.sample(noise, q.x * 0.16 + twist.origin.x + 0.5, q.y * 0.16 + twist.origin.y + 0.2) - 0.5
                        let u = q.x * 0.105 + wx * 0.16 + twist.origin.x, v = q.y * 0.235 + wy * 0.16 + twist.origin.y
                        for k in 0..<n {
                            let o = Self.origins[k]
                            var score = NoiseMap.sample(noise, u + o.x, v + o.y)
                            score += 0.11 * NoiseMap.sample(noise, p.x * 0.15 + o.y, p.y * 0.15 + o.x)
                            if let plume, plume.index == k { score += plume.boost(at: p) }
                            scores.append(score)
                        }
                    }
                }
            }
        }
        let points = scores.count / n
        guard points > 0 else { return }

        let softness: Float = 0.006
        var weights = [Float](repeating: 0, count: n), areas = weights
        for iteration in 0..<iterations {
            for k in 0..<n { areas[k] = 0 }
            var base = 0
            while base < scores.count {
                var peak: Float = -9
                for k in 0..<n {
                    weights[k] = scores[base + k] + offsets[k]
                    peak = max(peak, weights[k])
                }
                var sum: Float = 0
                for k in 0..<n {
                    weights[k] = exp((weights[k] - peak) / softness)
                    sum += weights[k]
                }
                for k in 0..<n { areas[k] += weights[k] / sum }
                base += n
            }
            let gain: Float = Double(iteration) < Double(iterations) * 0.5 ? 0.06 : 0.025
            var mean: Float = 0
            for k in 0..<n {
                let step = gain * log((Float(ratios[k]) + 2e-4) / (areas[k] / Float(points) + 2e-4))
                offsets[k] += max(-0.14, min(0.14, step))
                mean += offsets[k] / Float(n)
            }
            for k in 0..<n { offsets[k] -= mean }
        }
    }

    /// Bir noktada görünen rengin sırası. Testler alan oranını bununla ölçer.
    func dominantColor(at p: SIMD2<Float>, count n: Int) -> Int {
        var q = warp.withUnsafeBufferPointer { Self.sample($0, count: Self.grid, at: p) } - swirl.center
        let angle = swirl.rotation + swirl.twist * exp(-(q * q).sum() * 1.7), c = cos(angle), s = sin(angle)
        q = SIMD2(c * q.x - s * q.y, s * q.x + c * q.y)
        return NoiseMap.values.withUnsafeBufferPointer { noise in
            let wx = NoiseMap.sample(noise, q.x * 0.16 + swirl.origin.y, q.y * 0.16 + swirl.origin.x) - 0.5
            let wy = NoiseMap.sample(noise, q.x * 0.16 + swirl.origin.x + 0.5, q.y * 0.16 + swirl.origin.y + 0.2) - 0.5
            let u = q.x * 0.105 + wx * 0.16 + swirl.origin.x, v = q.y * 0.235 + wy * 0.16 + swirl.origin.y
            var best = 0
            var peak: Float = -9
            for k in 0..<n {
                let o = Self.origins[k]
                let score = NoiseMap.sample(noise, u + o.x, v + o.y) + 0.11 * NoiseMap.sample(noise, p.x * 0.15 + o.y, p.y * 0.15 + o.x) + offsets[k]
                if score > peak { peak = score; best = k }
            }
            return best
        }
    }

    // MARK: Kayıt

    /// 24×24 kaydırma vektörü, bileşen başına bir bayt (1152 bayt). Karıştırılmadıysa `nil`.
    public func pack() -> Data? {
        guard isTouched else { return nil }
        if let packed { return packed }
        let count = Self.packedGrid
        var bytes = [UInt8]()
        bytes.reserveCapacity(count * count * 2)
        warp.withUnsafeBufferPointer { warp in
            for j in 0..<count {
                for i in 0..<count {
                    let p = Self.position(i, j, of: count)
                    let shift = (Self.sample(warp, count: Self.grid, at: p) - p) / 2
                    for value in [shift.x, shift.y] {
                        bytes.append(UInt8(bitPattern: Int8((max(-1, min(1, value)) * 127).rounded())))
                    }
                }
            }
        }
        packed = Data(bytes)
        return packed
    }

    private func unpack(_ data: Data) {
        let count = Self.packedGrid
        let bytes = [UInt8](data)
        guard bytes.count == count * count * 2 else { return }
        let shifts = (0..<count * count).map { k in
            SIMD2(Float(Int8(bitPattern: bytes[k * 2])), Float(Int8(bitPattern: bytes[k * 2 + 1]))) / 127 * 2
        }
        shifts.withUnsafeBufferPointer { shifts in
            for j in 0..<Self.grid {
                for i in 0..<Self.grid {
                    let p = Self.position(i, j, of: Self.grid)
                    warp[j * Self.grid + i] = p + Self.sample(shifts, count: count, at: p)
                }
            }
        }
        isTouched = true
        packed = data
        version += 1
    }

    public func snapshot() -> Snapshot { Snapshot(warp: warp, isTouched: isTouched, packed: packed) }

    public func restore(_ snapshot: Snapshot) {
        warp = snapshot.warp
        isTouched = snapshot.isTouched
        packed = snapshot.packed
        version += 1
    }
}
