import Foundation

/// Paylaşım görsellerinde günlerin yerleri. Ölçüler görselin genişliği cinsindendir, merkez (0, 0).
public struct ShareLayout: Sendable {
    public let centers: [SIMD2<Double>]
    public let radius: Double

    /// İlk gün merkezde, son gün kenarda: ayçiçeği dizilimi. `reach` dizilimin toplam yarıçapıdır.
    public static func galaxy(count: Int, reach: Double) -> ShareLayout {
        guard count > 1 else { return ShareLayout(centers: count == 1 ? [SIMD2()] : [], radius: reach * 0.5) }
        let step = reach / (Double(count).squareRoot() + 0.85)
        let raw = (0..<count).map { i -> SIMD2<Double> in
            let angle = Double(i) * 2.399963, r = step * (Double(i) + 0.5).squareRoot()
            return SIMD2(cos(angle), sin(angle)) * r
        }
        let middle = raw.reduce(SIMD2<Double>(), +) / Double(count)
        return ShareLayout(centers: raw.map { $0 - middle }, radius: step * 0.77)
    }

    /// Büyük kürenin çevresinde, `inner` ile `outer` arasında dönen halkalar. Günler tepeden başlayıp saat yönünde ilerler.
    public static func orbits(count: Int, inner: Double, outer: Double, largest: Double) -> ShareLayout {
        guard count > 0 else { return ShareLayout(centers: [], radius: largest) }
        let band = outer - inner
        for rings in 1...24 {
            let lane = band / Double(rings), radius = min(largest, lane * 0.44)
            let radii = (0..<rings).map { inner + lane * (Double($0) + 0.5) }
            let capacity = radii.map { Int(2 * Double.pi * $0 / (radius * 2.24)) }, total = capacity.reduce(0, +)
            guard total >= count else { continue }
            var centers: [SIMD2<Double>] = [], used = 0, seen = 0
            for (ring, r) in radii.enumerated() {
                seen += capacity[ring]
                // Halkalar sığdıkları kadar orantılı dolar.
                let share = Int((Double(count) * Double(seen) / Double(total)).rounded()) - used
                for i in 0..<share {
                    let angle = 2 * Double.pi * (Double(i) / Double(share)) - Double.pi / 2 + Double(ring) * 0.35
                    centers.append(SIMD2(cos(angle), sin(angle)) * r)
                }
                used += share
            }
            return ShareLayout(centers: centers, radius: radius)
        }
        return ShareLayout(centers: [], radius: 0)
    }
}
