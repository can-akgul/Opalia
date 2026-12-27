import Foundation

/// `#RRGGBB` biçiminde saklanan renk. Kayıtların taşınabilir ve okunur kalmasını sağlar.
public struct HexColor: Hashable, Sendable, Codable, CustomStringConvertible {
    public let value: UInt32

    public init(_ value: UInt32) { self.value = value & 0xFFFFFF }

    public init(red: Double, green: Double, blue: Double) {
        func byte(_ v: Double) -> UInt32 { UInt32((min(1, max(0, v)) * 255).rounded()) }
        self.init(byte(red) << 16 | byte(green) << 8 | byte(blue))
    }

    public init?(string: String) {
        let digits = string.hasPrefix("#") ? String(string.dropFirst()) : string
        guard digits.count == 6, let value = UInt32(digits, radix: 16) else { return nil }
        self.init(value)
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let text = try container.decode(String.self)
        guard let color = HexColor(string: text) else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Geçersiz renk: \(text)")
        }
        self = color
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(description)
    }

    public var description: String {
        let digits = String(value, radix: 16, uppercase: true)
        return "#" + String(repeating: "0", count: 6 - digits.count) + digits
    }

    public var rgb: SIMD3<Float> {
        SIMD3(Float(value >> 16 & 255), Float(value >> 8 & 255), Float(value & 255)) / 255
    }

    var oklab: SIMD3<Double> {
        func linear(_ v: Float) -> Double {
            let v = Double(v)
            return v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4)
        }
        let c = rgb
        let r = linear(c.x), g = linear(c.y), b = linear(c.z)
        let l = cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b)
        let m = cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b)
        let s = cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)
        let L = 0.2104542553 * l + 0.793617785 * m - 0.0040720468 * s
        let A = 1.9779984951 * l - 2.428592205 * m + 0.4505937099 * s
        let B = 0.0259040371 * l + 0.7827717662 * m - 0.808675766 * s
        return SIMD3(L, A, B)
    }

    /// Gözün algıladığı fark. 0,07 altı iki rengi kürede ayırt etmek zordur.
    public func distance(to other: HexColor) -> Double {
        let d = oklab - other.oklab
        return (d * d).sum().squareRoot()
    }

    /// Çok koyu ya da gri özel renkleri camda okunacak kadar parlatır.
    public var legible: HexColor {
        let source = OKLCH(self)
        var lifted = source
        lifted.lightness = min(0.93, max(0.56, source.lightness))
        lifted.chroma = max(0.055, source.chroma)
        return lifted == source ? self : lifted.hex
    }
}
