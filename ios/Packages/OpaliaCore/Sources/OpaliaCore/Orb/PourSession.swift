import Foundation

/// Bir günün döküm oturumu: miktarlar, sıvı seviyesi, karıştırma ve adım adım geri alma.
public final class PourSession {
    public struct Portion: Hashable, Sendable {
        public let potionID: String
        public let name: String
        public let color: HexColor
        public var amount: Double
    }

    private struct Step {
        let portions: [Portion]
        let field: ColorField.Snapshot
        let isFull: Bool
    }

    /// Parmağın sıvıya verdiği hız. Parmak durunca ya da kalkınca akış ağdalı biçimde sönerek sürer.
    private struct Current {
        static let damping: Float = 6, topSpeed: Float = 2.4, stillSpeed: Float = 0.03
        /// Parmak bu kadar süre kıpırdamazsa durmuş sayılır.
        static let patience = 0.05

        var point = SIMD2<Float>()
        var velocity = SIMD2<Float>()
        var moved = SIMD2<Float>()
        var idle = 0.0

        var speed: Float { (velocity * velocity).sum().squareRoot() }

        /// Son karede alınan yoldan hızı yumuşakça izler.
        mutating func follow(_ dt: Double) {
            guard moved != SIMD2() else { return idle += dt }
            velocity += (moved / Float(dt) - velocity) * Float(1 - exp(-dt * 20))
            if speed > Self.topSpeed { velocity *= Self.topSpeed / speed }
            moved = SIMD2()
            idle = 0
        }
    }

    public let day: DayKey
    public let field: ColorField
    public private(set) var portions: [Portion]
    public private(set) var level: Double
    public private(set) var activeIndex: Int?
    public private(set) var holdTime = 0.0
    public private(set) var plume: ColorField.Plume?
    public private(set) var slosh = 0.0
    public private(set) var isStirring = false

    private var isFull: Bool
    private var plumeIsFed = false
    private var history: [Step] = []
    private var current: Current?
    private var pendingSolves = 60

    public init(day: DayKey, look: OrbLook? = nil) {
        self.day = day
        field = ColorField(seed: look?.seed ?? day.orbSeed, packedWarp: look?.warp)
        portions = (look?.mix ?? []).map { Portion(potionID: $0.potionID, name: $0.name, color: $0.color, amount: $0.ratio * 2.4) }
        level = look == nil ? 0 : 1
        isFull = look != nil
        if !portions.isEmpty { field.solve(ratios, iterations: 45, fromScratch: true) }
    }

    // MARK: Durum

    public var isEmpty: Bool { portions.isEmpty }
    /// Parmak kalktıktan sonra sıvı hâlâ süzülüyor mu?
    public var isFlowing: Bool { current != nil }
    public var canUndo: Bool { !history.isEmpty }
    public var total: Double { portions.reduce(0) { $0 + $1.amount } }
    public var ratios: [Double] {
        let total = max(total, .leastNonzeroMagnitude)
        return portions.map { $0.amount / total }
    }
    public var percents: [Int] { Percent.round(ratios) }
    public var mix: [ColorShare] {
        zip(portions, ratios).map { ColorShare(potionID: $0.potionID, name: $0.name, color: $0.color, ratio: $1) }
    }
    public func look(texture: OrbTexture) -> OrbLook {
        OrbLook(seed: day.orbSeed, warp: field.pack(), mix: mix, texture: texture)
    }

    /// Sıvı yüzeyinin küre içindeki yüksekliği (-1…1).
    public var surface: Double { min(1, level * 2.06 - 1.03) }

    // MARK: Döküm

    public func canPour(potionID: String, color: HexColor) -> Bool {
        index(potionID, color) != nil || portions.count < ColorField.maxColors
    }

    public func begin(potionID: String, name: String, color: HexColor) {
        guard canPour(potionID: potionID, color: color) else { return }
        mark()
        let index: Int
        if let existing = self.index(potionID, color) {
            index = existing
        } else {
            portions.append(Portion(potionID: potionID, name: name, color: color, amount: 0.0001))
            index = portions.count - 1
        }
        activeIndex = index
        holdTime = 0
        plume = ColorField.Plume(index: index, strength: plume?.index == index ? plume!.strength : 0, y: 0)
        plumeIsFed = true
    }

    public func end() {
        activeIndex = nil
        plumeIsFed = false
        slosh = max(slosh, 0.8)
    }

    /// Yavaş başlar, basılı tuttukça hızlanır.
    private var rate: Double { 0.2 + pow(min(1, holdTime / 1.9), 1.4) }

    // MARK: Karıştırma

    public func beginStir() {
        mark()
        isStirring = true
        current = nil
    }

    public func stir(at point: SIMD2<Float>, by delta: SIMD2<Float>) {
        field.push(at: point, by: delta)
        var next = current ?? Current()
        next.point = point + delta
        next.moved += delta
        current = next
        pendingSolves = max(pendingSolves, 12)
    }

    public func endStir() { isStirring = false }

    // MARK: Düzeltme

    /// Bir rengi çıkarır; kalanlar yeniden %100'e tamamlanır. Son renk çıkarılamaz.
    public func remove(at index: Int) {
        guard portions.indices.contains(index), portions.count > 1, activeIndex == nil else { return }
        mark()
        portions.remove(at: index)
        plume = nil
        field.solve(ratios, iterations: 45, fromScratch: true)
        slosh = 0.6
        pendingSolves = 60
    }

    @discardableResult
    public func undo() -> Bool {
        guard activeIndex == nil, let step = history.popLast() else { return false }
        portions = step.portions
        field.restore(step.field)
        isFull = step.isFull
        plume = nil
        current = nil
        slosh = 0.6
        pendingSolves = 60
        return true
    }

    /// Kayıttan sonra küre dolu görünür ve geri alma geçmişi kapanır. Akış da durur: görünen desen kaydedilendir.
    public func seal() {
        current = nil
        isFull = true
        history = []
    }

    private func mark() {
        history.append(Step(portions: portions, field: field.snapshot(), isFull: isFull))
        if history.count > 40 { history.removeFirst() }
    }

    private func index(_ potionID: String, _ color: HexColor) -> Int? {
        portions.firstIndex { $0.potionID == potionID && $0.color == color }
    }

    // MARK: Zaman

    public func advance(by dt: Double, clock: Double) {
        if let activeIndex {
            holdTime += dt
            let amount = rate * dt
            portions[activeIndex].amount += amount
            let surface = Float(min(0.92, level * 2.06 - 1.03))
            plume?.y = max(-0.75, surface - 0.35)
            if portions.count > 1 {
                let sway = Float(sin(clock * 3.1) * 0.012)
                let down = -min(0.022, 0.006 + Float(amount) * 0.7)
                field.push(at: SIMD2(sway * 6, max(-0.5, surface - 0.45)), by: SIMD2(sway, down), radius: 0.42)
            }
            slosh += (1 - slosh) * min(1, dt * 5)
            pendingSolves = max(pendingSolves, 30)
        } else {
            slosh *= exp(-dt * 1.9)
        }

        if var plume {
            let target: Float = plumeIsFed ? 0.75 : 0
            plume.strength += (target - plume.strength) * Float(min(1, dt * (plumeIsFed ? 5 : 2.2)))
            pendingSolves = max(pendingSolves, 2)
            if !plumeIsFed, plume.strength < 0.012 {
                self.plume = nil
                pendingSolves = 40
            } else {
                self.plume = plume
            }
        }

        if dt > 0, var flow = current {
            flow.follow(dt)
            if !isStirring || flow.idle > Current.patience {
                let move = flow.velocity * Float(dt)
                field.push(at: flow.point, by: move, radius: 0.42)
                flow.point += move
                flow.velocity *= exp(-Float(dt) * Current.damping)
                pendingSolves = max(pendingSolves, 12)
            }
            // Parmak camdayken duran akış yeniden başlayabilir; kalkınca biter.
            current = !isStirring && flow.speed < Current.stillSpeed ? nil : flow
        }

        let total = total
        let target: Double = isEmpty ? 0 : isFull || total > 1.5 ? 1 : 0.10 + 0.90 * (1 - exp(-total * 2))
        level += (target - level) * min(1, dt * 4.5)
        if target == 1, level > 0.985 { level = 1 }
        if target == 0, level < 0.01 { level = 0 }

        if pendingSolves > 0, !isEmpty {
            field.solve(ratios, level: Float(max(0.12, level)), plume: plume, iterations: 6)
            pendingSolves -= 1
        }
    }
}
