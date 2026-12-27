import OpaliaCore
import SwiftUI

/// Kilit ekranı için: saat ve simgelere yer kalsın diye küre ortanın altında, yazı yok.
struct WallpaperPicture: View {
    static let center = 0.60

    let summary: PeriodSummary
    let orbs: UIImage
    let sky: UIImage?
    let size: CGSize

    var body: some View {
        ZStack {
            SkyBackdrop(sky: sky)
            Image(uiImage: orbs).resizable()
            OrbImage(look: summary.summary.look, size: size.width * 0.58)
                .shadow(color: .black.opacity(0.6), radius: 26, y: 18)
                .position(x: size.width / 2, y: size.height * Self.center)
        }
        .frame(width: size.width, height: size.height)
    }
}

/// Dönemin bütün küreleri tek bir gökadada: ilk gün merkezde, son gün kenarda.
struct PosterPicture: View {
    static let center = 0.51

    let summary: PeriodSummary
    let showsNames: Bool
    let orbs: UIImage
    let sky: UIImage?

    var body: some View {
        let size = ShareRenderer.posterSize
        ZStack {
            SkyBackdrop(sky: sky)
            Image(uiImage: orbs).resizable()
            VStack(spacing: 0) {
                Text(verbatim: summary.period).font(.rounded(summary.kind == .year ? 52 : 32, .heavy)).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.6)
                Text("\(summary.summary.dayCount) gün").font(.rounded(13, .semibold)).foregroundStyle(Color.muted).padding(.top, 2)
                Spacer()
                MixBar(mix: summary.summary.shares, rest: summary.summary.rest).frame(width: 200)
                if showsNames { MixLegend(mix: summary.summary.shares, rest: summary.summary.rest).foregroundStyle(Color.ink).scaleEffect(0.75).padding(.top, 6) }
                Text(verbatim: Brand.name).font(.rounded(11, .bold)).foregroundStyle(Color.muted).padding(.top, 8)
            }
            .padding(.horizontal, 24)
            .padding(.top, summary.kind == .year ? 22 : 34)
            .padding(.bottom, 20)
        }
        .frame(width: size.width, height: size.height)
    }
}

struct SkyBackdrop: View {
    let sky: UIImage?

    var body: some View {
        ZStack {
            Color.night
            if let sky { Image(uiImage: sky).resizable() }
        }
    }
}
