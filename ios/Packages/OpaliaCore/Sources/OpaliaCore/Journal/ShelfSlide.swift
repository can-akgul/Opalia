import Foundation

/// Kayan rafın fiziği: parmak, savrulma, uçlarda yaylanma ve şişelerin salınımı.
/// Uzunluklar punto, açılar radyandır; konum sola kaydıkça büyür.
public struct ShelfSlide: Sendable {
    public struct Bottle: Sendable {
        public fileprivate(set) var angle = 0.0
        fileprivate var spin = 0.0

        /// Sıvının çalkantısı, 0…1
        public var slosh: Double { min(1, abs(spin) * 0.5 + abs(angle) * 2.4) }
    }

    public static let maxLean = 0.23

    public private(set) var offset = 0.0
    public private(set) var velocity = 0.0
    public private(set) var bottles: [Bottle] = []
    public private(set) var limit = 0.0
    public private(set) var isHeld = false
    private var grip = 0.0

    public init() {}

    public mutating func configure(count: Int, limit: Double) {
        if bottles.count != count { bottles = Array(repeating: Bottle(), count: count) }
        self.limit = max(0, limit)
        if !isHeld { offset = min(self.limit, max(0, offset)) }
    }

    // MARK: Parmak

    public mutating func grab() {
        isHeld = true
        velocity = 0
        grip = offset
    }

    /// `translation`: parmağın sağa aldığı yol. Uçları aşan çekiş ağırlaşır.
    public mutating func drag(_ translation: Double, velocity: Double) {
        guard isHeld else { return }
        let target = grip - translation, inside = min(limit, max(0, target))
        offset = inside + (target - inside) * 0.35
        self.velocity = -velocity
    }

    public mutating func release(velocity: Double) {
        isHeld = false
        self.velocity = -velocity
    }

    /// Verilen konuma hemen gider.
    public mutating func jump(to offset: Double) { self.offset = min(limit, max(0, offset)) }

    // MARK: Zaman

    public mutating func advance(by dt: Double) {
        if isHeld {
            velocity *= exp(-dt * 6) // duran parmakta şişeler durulur
        } else {
            offset += velocity * dt
            let edge = min(limit, max(0, offset))
            if edge != offset { velocity += ((edge - offset) * 220 - velocity * 26) * dt } else { velocity *= exp(-dt * 2.6) }
            if abs(velocity) < 2, abs(edge - offset) < 0.3 {
                velocity = 0
                offset = edge
            }
        }
        let lean = min(Self.maxLean, max(-Self.maxLean, velocity * 0.00026))
        for index in bottles.indices {
            let stiffness = 120 + Double(index * 37 % 5) * 16 // her şişe biraz farklı ağırlıkta
            bottles[index].spin += ((lean - bottles[index].angle) * stiffness - bottles[index].spin * 7.5) * dt
            bottles[index].angle += bottles[index].spin * dt
        }
    }

    /// Raf durmuş, şişeler dikilmiş.
    public var isCalm: Bool { !isHeld && velocity == 0 && bottles.allSatisfy { abs($0.angle) < 0.004 && abs($0.spin) < 0.05 } }
}
