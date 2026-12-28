import OpaliaCore
import SwiftUI

extension View {
    /// Buzlu cam: partnerin küresinin rengini sezdirir, desenini göstermez.
    func veiled(_ isVeiled: Bool, size: CGFloat) -> some View {
        blur(radius: isVeiled ? size * 0.14 : 0)
            .saturation(isVeiled ? 0.75 : 1)
            .overlay {
                if isVeiled {
                    Circle()
                        .fill(RadialGradient(colors: [.white.opacity(0.62), Color(HexColor(0xDEE4EE)).opacity(0.30), Color(HexColor(0xB4BCCC)).opacity(0.26)],
                                             center: UnitPoint(x: 0.34, y: 0.26), startRadius: 0, endRadius: size * 0.75))
                        .overlay(Circle().strokeBorder(.white.opacity(0.5), lineWidth: 1.5))
                }
            }
            .clipShape(Circle())
    }
}
