import Foundation

/// Fanustaki kürelerin fiziği. Birim küre içinde konum tabanlı (Verlet) çarpışma.
public final class DomePhysics {
    public private(set) var positions: [SIMD3<Float>]
    /// Kürenin ekrandaki yuvarlanma açısı.
    public private(set) var rolls: [Float]
    public let radius: Float
    /// Takımyıldızı düzenine geçiş (0 serbest, 1 dizili).
    public private(set) var alignment: Float = 0
    public var isConstellation = false
    public var gravity = SIMD3<Float>(0, -1, 0)

    private var previous: [SIMD3<Float>]
    private var targets: [SIMD3<Float>]
    private var shakeFrames = 0
    /// Tepeden bırakılmış ve henüz bir yere değmemiş küre.
    private var falling: Int?
    private var random = SeededRandom(seed: 5)
    private let cells: Int
    private var heads: [Int32]
    private var links: [Int32]

    public var count: Int { positions.count }
    /// Fanusa girmiş küreler; kalanlar tepede sırasını bekler ve çizilmemelidir.
    public private(set) var released: Int

    /// `startsEmpty` ise küreler `release` ile sırayla bırakılır.
    public init(count: Int, startsEmpty: Bool = false) {
        released = startsEmpty ? 0 : count
        radius = min(0.2, 0.64 / cbrt(Float(max(1, count))))
        cells = max(1, Int(1 / radius))
        heads = [Int32](repeating: -1, count: cells * cells * cells)
        links = [Int32](repeating: -1, count: count)
        rolls = (0..<count).map(Float.init)
        positions = (0..<count).map { i in
            let angle = Float(i) * 2.39996, y = 1 - (Float(i) + 0.5) / Float(count) * 2, r = (1 - y * y).squareRoot() * 0.75
            return SIMD3(cos(angle) * r, y * 0.7, sin(angle) * r)
        }
        previous = positions
        // Günler küre yüzeyinde tek bir sarmal boyunca ilerler.
        let turns = max(2, Float(count).squareRoot() * 0.62)
        targets = (0..<count).map { i in
            let u = (Float(i) + 0.5) / Float(count), y = 1 - 2 * u, angle = u * turns * 6.283
            let depth = 0.80 + 0.14 * sin(Float(i) * 12.9898), r = (1 - y * y).squareRoot() * depth
            return SIMD3(cos(angle) * r, y * depth, sin(angle) * r)
        }
        if !startsEmpty { for _ in 0..<90 { settle() } }
    }

    /// Toplam `total` küre içeride olana dek sıradakileri tepeden bırakır.
    public func release(upTo total: Int) {
        while released < min(total, count) {
            let angle = Float(released) * 2.39996, spread = min(0.22, radius * 1.4)
            positions[released] = SIMD3(cos(angle) * spread, 0.93 - radius, sin(angle) * spread)
            previous[released] = positions[released] + SIMD3(0, 0.012, 0)
            released += 1
        }
    }

    public func shake() { shakeFrames = 26 }

    /// Bir küreyi fanusun tepesinden bırakır.
    public func drop(_ index: Int) {
        guard positions.indices.contains(index) else { return }
        let length = max(0.001, (gravity * gravity).sum().squareRoot())
        positions[index] = gravity * (-(0.96 - radius) / length)
        previous[index] = positions[index]
        falling = index
    }

    /// Bırakılan küre ilk kez bir yere değdiyse bir kez `true` döner.
    public private(set) var hasLanded = false

    /// Fanusu parmakla döndürür (radyan).
    public func rotate(yaw: Float, pitch: Float) {
        let cy = cos(yaw), sy = sin(yaw), cx = cos(pitch), sx = sin(pitch)
        func turn(_ v: SIMD3<Float>) -> SIMD3<Float> {
            let x = v.x * cy + v.z * sy, z = v.z * cy - v.x * sy
            return SIMD3(x, v.y * cx - z * sx, v.y * sx + z * cx)
        }
        for i in positions.indices {
            positions[i] = turn(positions[i])
            previous[i] = turn(previous[i])
            targets[i] = turn(targets[i])
        }
    }

    /// Bir kare ilerletir; duyulacak kadar sert çarpışma sayısını döndürür.
    @discardableResult
    public func advance() -> Int {
        hasLanded = false
        alignment += ((isConstellation ? 1 : 0) - alignment) * 0.08
        guard isConstellation else { return settle() }
        for i in positions.indices {
            positions[i] += (targets[i] - positions[i]) * 0.07
            previous[i] = positions[i]
        }
        if let index = falling {
            let gap = targets[index] - positions[index]
            if (gap * gap).sum() < 0.0004 { land() }
        }
        return 0
    }

    private func land() {
        falling = nil
        hasLanded = true
    }

    private func cell(_ v: Float) -> Int { max(0, min(cells - 1, Int((v + 1) / 2 * Float(cells)))) }

    @discardableResult
    private func settle() -> Int {
        let count = released, diameter = radius * 2, wall = 0.97 - radius
        let limit = SIMD3<Float>(repeating: 0.05), shake: Float = shakeFrames > 0 ? 0.020 : 0
        if shakeFrames > 0 { shakeFrames -= 1 }
        var hits = 0

        for i in 0..<count {
            let velocity = ((positions[i] - previous[i]) * 0.985).clamped(lowerBound: -limit, upperBound: limit)
            previous[i] = positions[i]
            positions[i] += velocity + gravity * 0.0009
            if shake > 0 {
                let kick = SIMD3(Float(random.unit()), Float(random.unit()), Float(random.unit())) - 0.5
                positions[i] += kick * shake - gravity * (shake * 0.28)
            }
        }

        for _ in 0..<3 {
            for c in heads.indices { heads[c] = -1 }
            for i in 0..<count {
                let p = positions[i], slot = cell(p.x) + cells * (cell(p.y) + cells * cell(p.z))
                links[i] = heads[slot]
                heads[slot] = Int32(i)
            }
            for i in 0..<count {
                let x = cell(positions[i].x), y = cell(positions[i].y), z = cell(positions[i].z)
                for cz in max(0, z - 1)...min(cells - 1, z + 1) {
                    for cy in max(0, y - 1)...min(cells - 1, y + 1) {
                        for cx in max(0, x - 1)...min(cells - 1, x + 1) {
                            var j = Int(heads[cx + cells * (cy + cells * cz)])
                            while j >= 0 {
                                if j > i {
                                    let d = positions[i] - positions[j], squared = (d * d).sum()
                                    if squared < diameter * diameter, squared > 1e-9 {
                                        let distance = squared.squareRoot(), push = d * ((diameter - distance) / distance * 0.5)
                                        if diameter - distance > 0.012 { hits += 1 }
                                        if i == falling || j == falling { land() }
                                        positions[i] += push
                                        positions[j] -= push
                                    }
                                }
                                j = Int(links[j])
                            }
                        }
                    }
                }
                let length = (positions[i] * positions[i]).sum().squareRoot()
                if length > wall {
                    if i == falling, (positions[i] * gravity).sum() > 0 { land() }
                    positions[i] *= wall / length
                    previous[i] += (positions[i] - previous[i]) * 0.12
                }
            }
        }
        for i in 0..<count { rolls[i] -= (positions[i].x - previous[i].x) / radius }
        return hits
    }
}
