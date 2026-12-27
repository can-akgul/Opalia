import OpaliaCore
import SwiftUI

/// 9:16 hikâye kartı.
struct ShareCard: View {
    nonisolated static let size = CGSize(width: 360, height: 640)

    let summary: PeriodSummary
    let showsNames: Bool
    let sky: UIImage?

    var body: some View {
        VStack(spacing: 0) {
            Text(summary.title).font(.rounded(30, .heavy)).foregroundStyle(Color.ink)
            Text(verbatim: summary.period).font(.rounded(17)).foregroundStyle(Color.muted).padding(.top, 4)
            Spacer()
            OrbImage(look: summary.summary.look, size: 250).shadow(color: .black.opacity(0.6), radius: 26, y: 18)
            Spacer()
            MixBar(mix: summary.summary.shares, rest: summary.summary.rest)
            if showsNames { MixLegend(mix: summary.summary.shares, rest: summary.summary.rest).foregroundStyle(Color.ink).padding(.top, 14) }
            Text(verbatim: Brand.name).font(.rounded(15, .bold)).foregroundStyle(Color.muted).padding(.top, 22)
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 48)
        .frame(width: Self.size.width, height: Self.size.height)
        .background { SkyBackdrop(sky: sky) }
    }
}

/// Renk paylarını gösteren yatay çubuk.
struct MixBar: View {
    let mix: [ColorShare]
    let rest: Double

    var body: some View {
        GeometryReader { proxy in
            HStack(spacing: 0) {
                ForEach(mix) { share in Rectangle().fill(Color(share.color)).frame(width: proxy.size.width * share.ratio) }
                Rectangle().fill(.white.opacity(0.22))
            }
        }
        .frame(height: 12)
        .clipShape(Capsule())
    }
}
