import Foundation

/// Partnere giden verinin tamamı. Not, fotoğraf ve duygu adları bu türde yer almadığı için gönderilemez.
public struct PartnerPayload: Codable, Hashable, Sendable {
    public struct Tint: Codable, Hashable, Sendable {
        public let color: HexColor
        public let ratio: Double
    }

    public let day: DayKey
    public let seed: UInt32
    public let warp: Data?
    public let tints: [Tint]
    public let texture: OrbTexture
    public let music: DayMusic?

    public init(sharing record: DayRecord) {
        day = record.day
        seed = record.look.seed
        warp = record.look.warp
        tints = record.look.mix.map { Tint(color: $0.color, ratio: $0.ratio) }
        texture = record.look.texture
        music = record.music
    }

    public var look: OrbLook {
        let mix = tints.enumerated().map { ColorShare(potionID: "partner-\($0)", name: "", color: $1.color, ratio: $1.ratio) }
        return OrbLook(seed: seed, warp: warp, mix: mix, texture: texture)
    }
}

/// Aynı günü ikisi de doldurunca iki küreden doğan ortak küre.
public enum SharedOrb {
    public static func look(mine: DayRecord, partner: PartnerPayload) -> OrbLook? {
        let mix = mine.look.mix.map { ($0.color, $0.ratio / 2) } + partner.tints.map { ($0.color, $0.ratio / 2) }
        let top = mix.sorted { $0.1 > $1.1 }.prefix(4), sum = top.reduce(0) { $0 + $1.1 }
        guard sum > 0 else { return nil }
        let shares = top.enumerated().map { ColorShare(potionID: "shared-\($0)", name: "", color: $1.0, ratio: $1.1 / sum) }
        return OrbLook(seed: mine.look.seed ^ partner.seed &* 31, mix: shares)
    }
}
