/// Hazır duygu kütüphanesi. Görünen adlar uygulama katmanında yerelleştirilir.
public enum Emotion: String, CaseIterable, Codable, Sendable {
    case joy, excitement, hope, love, pride, peace, focus, tired, longing, sad, anxiety, anger

    public var color: HexColor {
        switch self {
        case .joy: HexColor(0xFFD03A)
        case .excitement: HexColor(0xFF8A1F)
        case .hope: HexColor(0xFFD0B8)
        case .love: HexColor(0xFF66B0)
        case .pride: HexColor(0xDB5CFF)
        case .peace: HexColor(0x10B87A)
        case .focus: HexColor(0x3CE3FA)
        case .tired: HexColor(0x9478FF)
        case .longing: HexColor(0xAFC3DE)
        case .sad: HexColor(0x1F50F2)
        case .anxiety: HexColor(0x9CCB12)
        case .anger: HexColor(0xE8203A)
        }
    }
}

/// Tek dokunuşla uygulanan hazır paletler.
public enum PaletteTheme: String, CaseIterable, Codable, Sendable {
    case cosmic, pastel, deepNight, aurora, sunset

    public func apply(to color: HexColor) -> HexColor {
        var c = OKLCH(color)
        switch self {
        case .cosmic:
            return color
        case .pastel:
            c.lightness = 0.80 + (c.lightness - 0.72) * 0.60
            c.chroma *= 0.68
        case .deepNight:
            c.lightness *= 0.84
            c.chroma *= 0.95
        case .aurora:
            c = c.pulled(toward: 215, by: 0.10)
            c.lightness = c.lightness * 0.94 + 0.05
            c.chroma *= 0.88
        case .sunset:
            c = c.pulled(toward: 35, by: 0.12)
            c.lightness = c.lightness * 0.95 + 0.01
            c.chroma *= 0.95
        }
        return c.hex
    }
}
