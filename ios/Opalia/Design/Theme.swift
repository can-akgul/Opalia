import OpaliaCore
import SwiftUI

/// Görünen marka adı yalnızca buradan değişir. (Ana ekran adı: INFOPLIST_KEY_CFBundleDisplayName)
enum Brand {
    static let name = "Opalia"
}

/// Nötr koyu yüzeyler ve altın vurgu. Renk yalnızca küre ve şişelerden gelir.
extension Color {
    static let ink = Color(HexColor(0xF5F1EA))
    static let muted = Color(HexColor(0xA6A1A0))
    static let night = Color(HexColor(0x0A0A0C))
    static let gold = Color(HexColor(0xFFCF66))
    static let coral = Color(HexColor(0xD93A49))
    static let coralText = Color(HexColor(0xFF7A84))
    static let surfaceTop = Color(HexColor(0x2A282B))
    static let surfaceBottom = Color(HexColor(0x1E1C1F))
    static let field = Color(HexColor(0x38353A))
    static let hairline = Color.white.opacity(0.09)

    init(_ hex: HexColor) {
        self.init(.sRGB, red: Double(hex.rgb.x), green: Double(hex.rgb.y), blue: Double(hex.rgb.z))
    }
}

extension ShapeStyle where Self == LinearGradient {
    static var surface: LinearGradient { LinearGradient(colors: [.surfaceTop, .surfaceBottom], startPoint: .top, endPoint: .bottom) }
}

extension Font {
    static func rounded(_ size: CGFloat, _ weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .rounded).monospacedDigit()
    }
}
