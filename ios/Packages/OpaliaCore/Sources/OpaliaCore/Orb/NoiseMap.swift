import Foundation

/// Kenarları birbirine oturan yumuşak gürültü dokusu. İşlemci ve Metal aynı veriyi okur.
public enum NoiseMap {
    public static let size = 256

    public static let values: [Float] = {
        var out = [Float](repeating: 0, count: size * size)
        var random = SeededRandom(seed: 77)
        var amplitude: Float = 1, total: Float = 0
        func smooth(_ t: Float) -> Float { t * t * t * (t * (t * 6 - 15) + 10) }

        for cells in [5, 11, 23] {
            let slopes = (0..<cells * cells).map { _ -> SIMD2<Float> in
                let angle = Float(random.unit() * 2 * .pi)
                return SIMD2(cos(angle), sin(angle))
            }
            for y in 0..<size {
                let fy = Float(y) / Float(size) * Float(cells), iy = Int(fy), dy = fy - Float(iy), v = smooth(dy)
                for x in 0..<size {
                    let fx = Float(x) / Float(size) * Float(cells), ix = Int(fx), dx = fx - Float(ix), u = smooth(dx)
                    func corner(_ i: Int, _ j: Int) -> Float {
                        let slope = slopes[(iy + j) % cells * cells + (ix + i) % cells]
                        return slope.x * (dx - Float(i)) + slope.y * (dy - Float(j))
                    }
                    let top = corner(0, 0) * (1 - u) + corner(1, 0) * u
                    let bottom = corner(0, 1) * (1 - u) + corner(1, 1) * u
                    out[y * size + x] += (top * (1 - v) + bottom * v) * amplitude
                }
            }
            total += amplitude
            amplitude *= 0.34
        }
        return out.map { 0.5 + $0 / total * 0.95 }
    }()

    @inline(__always)
    static func sample(_ data: UnsafeBufferPointer<Float>, _ u: Float, _ v: Float) -> Float {
        let mask = size - 1
        let x = (u - u.rounded(.down)) * Float(size) - 0.5, y = (v - v.rounded(.down)) * Float(size) - 0.5
        let ix = Int(x.rounded(.down)), iy = Int(y.rounded(.down))
        let fx = x - Float(ix), fy = y - Float(iy)
        let row = (iy & mask) * size, next = ((iy + 1) & mask) * size
        let a = data[row + (ix & mask)], b = data[row + ((ix + 1) & mask)]
        let c = data[next + (ix & mask)], d = data[next + ((ix + 1) & mask)]
        return (a + (b - a) * fx) * (1 - fy) + (c + (d - c) * fx) * fy
    }
}
