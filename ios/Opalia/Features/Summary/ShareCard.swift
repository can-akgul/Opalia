import OpaliaCore
import SwiftUI

/// 9:16 paylaşım kartının önizlemesi ve paylaşma düğmesi.
struct ShareStudio: View {
    let summary: PeriodSummary
    @State private var showsNames = true
    @State private var sky: UIImage?
    @State private var card: UIImage?

    var body: some View {
        GeometryReader { proxy in
            let scale = min(1, (proxy.size.height - 210) / ShareCard.size.height, (proxy.size.width - 60) / ShareCard.size.width)
            VStack(spacing: 14) {
                ShareCard(summary: summary, showsNames: showsNames, sky: sky)
                    .clipShape(RoundedRectangle(cornerRadius: 30))
                    .overlay(RoundedRectangle(cornerRadius: 30).strokeBorder(.white.opacity(0.12)))
                    .scaleEffect(scale)
                    .frame(width: ShareCard.size.width * scale, height: ShareCard.size.height * scale)
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("share-card")
                Chip(title: Text("Duygu adlarını göster"), isOn: showsNames) { showsNames.toggle() }
                if let card {
                    ShareLink(item: Image(uiImage: card), preview: SharePreview(summary.title, image: Image(uiImage: card))) { Text("Paylaş") }
                        .buttonStyle(GoldButtonStyle())
                        .frame(maxWidth: 220)
                }
                Text("Notlar ve fotoğraflar karta hiçbir zaman eklenmez.").font(.rounded(13)).foregroundStyle(Color.muted)
            }
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .task(id: showsNames) {
            if sky == nil { sky = await Task.detached(operation: { NightSkyView.paint(ShareCard.size, 3) }).value }
            card = render()
        }
    }

    private func render() -> UIImage? {
        let renderer = ImageRenderer(content: ShareCard(summary: summary, showsNames: showsNames, sky: sky)
            .environment(\.displayScale, 3).environment(\.colorScheme, .dark))
        renderer.scale = 3
        renderer.isOpaque = true
        return renderer.uiImage
    }
}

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
        .background {
            ZStack {
                Color.night
                if let sky { Image(uiImage: sky).resizable() }
            }
        }
    }
}

/// Renk paylarını gösteren yatay çubuk.
private struct MixBar: View {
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
