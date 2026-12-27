import Foundation

/// Algısal renk uzayı. Tema dönüşümleri ve özel renk düzeltmeleri burada yapılır.
public struct OKLCH: Hashable, Sendable {
    public var lightness: Double
    public var chroma: Double
    /// Derece, 0..<360
    public var hue: Double

    public init(lightness: Double, chroma: Double, hue: Double) {
        self.lightness = lightness
        self.chroma = chroma
        self.hue = hue
    }

    public init(_ color: HexColor) {
        let lab = color.oklab
        lightness = lab.x
        chroma = (lab.y * lab.y + lab.z * lab.z).squareRoot()
        let angle = atan2(lab.z, lab.y) * 180 / .pi
        hue = (angle + 360).truncatingRemainder(dividingBy: 360)
    }

    /// Ekranın gösteremediği renkte parlaklık korunur, yalnızca doygunluk kısılır.
    public var hex: HexColor {
        let angle = hue * .pi / 180
        var chroma = chroma
        for _ in 0..<40 {
            let rgb = Self.linearRGB(l: lightness, a: chroma * cos(angle), b: chroma * sin(angle))
            if rgb.min() > -0.002, rgb.max() < 1.002 {
                return HexColor(red: Self.encode(rgb.x), green: Self.encode(rgb.y), blue: Self.encode(rgb.z))
            }
            chroma *= 0.96
        }
        return HexColor(red: lightness, green: lightness, blue: lightness)
    }

    public func pulled(toward target: Double, by amount: Double) -> OKLCH {
        let delta = (target - hue + 540).truncatingRemainder(dividingBy: 360) - 180
        var copy = self
        copy.hue = (hue + delta * amount + 360).truncatingRemainder(dividingBy: 360)
        return copy
    }

    private static func linearRGB(l: Double, a: Double, b: Double) -> SIMD3<Double> {
        func cube(_ v: Double) -> Double { v * v * v }
        let L = cube(l + 0.3963377774 * a + 0.2158037573 * b)
        let M = cube(l - 0.1055613458 * a - 0.0638541728 * b)
        let S = cube(l - 0.0894841775 * a - 1.291485548 * b)
        let red = 4.0767416621 * L - 3.3077115913 * M + 0.2309699292 * S
        let green = -1.2684380046 * L + 2.6097574011 * M - 0.3413193965 * S
        let blue = -0.0041960863 * L - 0.7034186147 * M + 1.707614701 * S
        return SIMD3(red, green, blue)
    }

    private static func encode(_ value: Double) -> Double {
        let v = min(1, max(0, value))
        return v <= 0.0031308 ? v * 12.92 : 1.055 * pow(v, 1 / 2.4) - 0.055
    }
}
