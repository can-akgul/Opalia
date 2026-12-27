import OpaliaCore
import SwiftUI

/// Uygulamanın arkasındaki gökyüzü. Açılışta bir kez arka planda çizilir.
struct NightSkyView: View {
    @State private var image: UIImage?
    @Environment(\.displayScale) private var scale

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                Color(HexColor(0x040405))
                if let image { Image(uiImage: image).resizable().transition(.opacity) }
            }
            .task(id: proxy.size) {
                let size = proxy.size, scale = scale
                guard size.width > 1, let sky = await Task.detached(priority: .userInitiated, operation: { Self.paint(size, scale) }).value else { return }
                withAnimation(.easeOut(duration: 0.5)) { image = sky }
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    nonisolated static func paint(_ size: CGSize, _ scale: CGFloat) -> UIImage? {
        let width = Int(size.width * 0.7), height = Int(size.height * 0.7)
        let bytes = NightSky.milkyWay(width: width, height: height)
        guard let provider = CGDataProvider(data: Data(bytes) as CFData), let space = CGColorSpace(name: CGColorSpace.sRGB),
              let band = CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4, space: space,
                                 bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue), provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
        else { return nil }
        let format = UIGraphicsImageRendererFormat()
        format.scale = scale
        format.opaque = true
        return UIGraphicsImageRenderer(size: size, format: format).image { context in
            context.cgContext.interpolationQuality = .high
            UIImage(cgImage: band).draw(in: CGRect(origin: .zero, size: size))
            for star in NightSky.stars(width: size.width, height: size.height) {
                let color: UIColor = switch star.tint {
                case .warm: UIColor(red: 1, green: 0.77, blue: 0.59, alpha: star.opacity)
                case .cool: UIColor(red: 0.69, green: 0.79, blue: 1, alpha: star.opacity)
                case .white: UIColor(red: 0.96, green: 0.96, blue: 0.98, alpha: star.opacity)
                }
                let center = CGPoint(x: star.x * size.width, y: star.y * size.height)
                if star.isBright {
                    for (radius, alpha) in [(4.0, 0.05), (2.6, 0.08)] {
                        UIColor(red: 0.82, green: 0.87, blue: 1, alpha: alpha).setFill()
                        context.cgContext.fillEllipse(in: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
                    }
                }
                color.setFill()
                context.cgContext.fillEllipse(in: CGRect(x: center.x - star.radius, y: center.y - star.radius, width: star.radius * 2, height: star.radius * 2))
            }
        }
    }
}
