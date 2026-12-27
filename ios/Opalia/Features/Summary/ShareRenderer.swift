import CoreTransferable
import OpaliaCore
import SwiftUI
import UniformTypeIdentifiers

/// Bir dönemden çıkarılabilen hazır paylaşımlar.
enum ShareFormat: CaseIterable, Hashable {
    case card, wallpaper, poster, video

    var title: LocalizedStringKey {
        switch self {
        case .card: "Kart"
        case .wallpaper: "Arka plan"
        case .poster: "Poster"
        case .video: "Video"
        }
    }

    /// Arka plan ve videoda duygu adı yazmaz.
    var canShowNames: Bool { self == .card || self == .poster }
}

/// Paylaşılacak dosya. Not, fotoğraf ve gün bilgisi hiçbir zaman içine girmez.
struct SharePicture: Transferable {
    let url: URL
    static var transferRepresentation: some TransferRepresentation { FileRepresentation(exportedContentType: .png) { SentTransferredFile($0.url) } }
}

struct ShareMovie: Transferable {
    let url: URL
    static var transferRepresentation: some TransferRepresentation { FileRepresentation(exportedContentType: .mpeg4Movie) { SentTransferredFile($0.url) } }
}

/// Kart, arka plan ve posteri tam boy çizer.
@MainActor
final class ShareRenderer {
    static let posterSize = CGSize(width: 400, height: 600), posterScale: CGFloat = 6

    private var skies: [String: UIImage] = [:]

    func picture(_ format: ShareFormat, of summary: PeriodSummary, showsNames: Bool, screen: (size: CGSize, scale: CGFloat)) async -> UIImage? {
        switch format {
        case .card:
            let sky = await sky(ShareCard.size, scale: 3)
            return flatten(ShareCard(summary: summary, showsNames: showsNames, sky: sky), scale: 3)
        case .wallpaper:
            let size = screen.size, sky = await sky(size, scale: screen.scale)
            let layout = ShareLayout.orbits(count: summary.looks.count, inner: 0.335, outer: 0.465, largest: 0.045)
            let middle = SIMD2(0.5, Double(size.height / size.width) * WallpaperPicture.center)
            guard let orbs = await orbs(summary.looks, layout, middle: middle, size: size, scale: screen.scale) else { return nil }
            return flatten(WallpaperPicture(summary: summary, orbs: orbs, sky: sky, size: size), scale: screen.scale)
        case .poster:
            let size = Self.posterSize, scale = Self.posterScale, sky = await sky(size, scale: scale)
            let layout = ShareLayout.galaxy(count: summary.looks.count, reach: 0.42)
            guard let orbs = await orbs(summary.looks, layout, middle: SIMD2(0.5, 1.5 * PosterPicture.center), size: size, scale: scale) else { return nil }
            return flatten(PosterPicture(summary: summary, showsNames: showsNames, orbs: orbs, sky: sky), scale: scale)
        case .video:
            return nil
        }
    }

    func sky(_ size: CGSize, scale: CGFloat) async -> UIImage? {
        let key = "\(Int(size.width))x\(Int(size.height))@\(scale)"
        if let sky = skies[key] { return sky }
        let sky = await Task.detached(priority: .userInitiated) { NightSkyView.paint(size, scale) }.value
        skies[key] = sky
        return sky
    }

    /// `middle` ve yerleşim genişlik cinsindendir.
    private func orbs(_ looks: [OrbLook], _ layout: ShareLayout, middle: SIMD2<Double>, size: CGSize, scale: CGFloat) async -> UIImage? {
        let width = Double(size.width * scale), centers = layout.centers.map { ($0 + middle) * width }
        return await SnapshotStudio.shared.orbs(looks, at: centers, radius: layout.radius * width, width: Int(width), height: Int(size.height * scale), scale: scale)
    }

    func flatten(_ view: some View, scale: CGFloat, isOpaque: Bool = true) -> UIImage? {
        let renderer = ImageRenderer(content: view.environment(\.displayScale, scale).environment(\.colorScheme, .dark).environment(\.locale, .app))
        renderer.scale = scale
        renderer.isOpaque = isOpaque
        return renderer.uiImage
    }
}

/// Paylaşım dosyalarının geçici klasörü. Her özet açılışında boşaltılır.
enum ShareFolder {
    private static let root = URL.temporaryDirectory.appending(path: "share")

    static func url(_ name: String, _ type: UTType) -> URL {
        let safe = name.map { $0.isLetter || $0.isNumber ? $0 : "-" }
        return root.appending(path: String(safe)).appendingPathExtension(for: type)
    }

    static func reset() {
        try? FileManager.default.removeItem(at: root)
        try? FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }
}
