import Foundation

/// Bir renk ve küredeki payı. Ad ve renk kaydın yapıldığı andaki haldir; gösterilirken raftaki iksir geçerlidir (`OrbLook.following`).
public struct ColorShare: Codable, Hashable, Identifiable, Sendable {
    public let potionID: String
    public var name: String
    public var color: HexColor
    public var ratio: Double

    public var id: String { potionID + color.description }

    public init(potionID: String, name: String, color: HexColor, ratio: Double) {
        self.potionID = potionID
        self.name = name
        self.color = color
        self.ratio = ratio
    }
}

extension Collection where Element == ColorShare {
    /// Tam sayı yüzdeler. Tam bir kürede toplam her zaman 100 olur.
    public var percents: [Int] { Percent.round(map(\.ratio)) }
}

public enum Percent {
    public static func round(_ ratios: [Double]) -> [Int] {
        let raw = ratios.map { $0 * 100 }
        var out = raw.map { Int($0.rounded(.down)) }
        let missing = Int(raw.reduce(0, +).rounded()) - out.reduce(0, +)
        let order = raw.indices.sorted { raw[$0] - Double(out[$0]) > raw[$1] - Double(out[$1]) }
        for index in order.prefix(max(0, missing)) { out[index] += 1 }
        return out
    }
}

public enum OrbTexture: Int, Codable, CaseIterable, Sendable {
    case glass, frost, gold

    /// Dokuyu açan en uzun seri.
    public var requiredStreak: Int {
        switch self {
        case .glass: 0
        case .frost: 7
        case .gold: 30
        }
    }
}

/// Bir küreyi çizmek için gereken her şey. Aynı değer her zaman aynı deseni verir.
public struct OrbLook: Codable, Hashable, Sendable {
    public var seed: UInt32
    public var warp: Data?
    public var mix: [ColorShare]
    public var texture: OrbTexture

    public init(seed: UInt32, warp: Data? = nil, mix: [ColorShare], texture: OrbTexture = .glass) {
        self.seed = seed
        self.warp = warp
        self.mix = mix
        self.texture = texture
    }

    public func makeField(small: Bool = false) -> ColorField {
        let field = ColorField(seed: seed, packedWarp: warp)
        field.solve(mix.map(\.ratio), iterations: small ? 26 : 45, fromScratch: true, samples: small ? 24 : 40)
        return field
    }
}
