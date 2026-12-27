import AVFoundation
import Observation
import OpaliaCore
import SwiftUI

/// Seçilen paylaşımı hazırlar. Bir kez hazırlanan aynı açılışta yeniden üretilmez.
@MainActor @Observable
final class ShareStudioModel {
    enum Output { case picture(UIImage, URL), movie(URL) }

    let summary: PeriodSummary
    var format = ShareFormat.card
    var showsNames = true
    private(set) var outputs: [String: Output] = [:]
    /// Videonun hazırlanan bölümü, 0...1
    private(set) var progress = 0.0
    private(set) var hasFailed = false

    @ObservationIgnored private let renderer = ShareRenderer()

    init(summary: PeriodSummary) { self.summary = summary }

    var key: String { "\(format)-\(format.canShowNames && showsNames)" }
    var output: Output? { outputs[key] }

    func prepare(screen: (size: CGSize, scale: CGFloat)) async {
        hasFailed = false
        guard output == nil else { return }
        let key = key, format = format
        if outputs.isEmpty { ShareFolder.reset() }
        do {
            if format == .video {
                progress = 0
                let url = try await RecapMovie(renderer: renderer).make(summary) { value in
                    // Ekran her karede değil, yüzde değişince yenilenir.
                    if value - progress >= 0.01 || value == 1 { progress = value }
                }
                outputs[key] = .movie(url)
            } else {
                let picture = await renderer.picture(format, of: summary, showsNames: showsNames, screen: screen)
                guard !Task.isCancelled else { return }
                guard let picture, let data = await Task.detached(operation: { picture.pngData() }).value else { throw RecapMovie.Failure.rendering }
                let url = ShareFolder.url("\(Brand.name) \(summary.period) \(key)", .png)
                try data.write(to: url)
                outputs[key] = .picture(picture, url)
            }
        } catch {
            if !Task.isCancelled { hasFailed = true }
        }
    }
}

/// Kart, arka plan, poster ve video: önizleme ve tek dokunuşla paylaşma.
struct ShareStudio: View {
    @State private var model: ShareStudioModel
    @State private var attempt = 0
    @Environment(\.displayScale) private var scale

    init(summary: PeriodSummary) { _model = State(initialValue: ShareStudioModel(summary: summary)) }

    var body: some View {
        VStack(spacing: 14) {
            PillPicker(selection: $model.format, options: ShareFormat.allCases.map { (value: $0, title: $0.title) })
                .padding(.top, 62)
            preview.frame(maxWidth: .infinity, maxHeight: .infinity)
            Chip(title: Text("Duygu adlarını göster"), isOn: model.showsNames) { model.showsNames.toggle() }
                .opacity(model.format.canShowNames ? 1 : 0)
                .disabled(!model.format.canShowNames)
                .accessibilityHidden(!model.format.canShowNames)
            share.frame(maxWidth: 220, minHeight: 56)
            Text("Notlar ve fotoğraflar karta hiçbir zaman eklenmez.").font(.rounded(13)).foregroundStyle(Color.muted)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 10)
        .task(id: "\(model.key)-\(attempt)") {
            await model.prepare(screen: (UIScreen.main.bounds.size, scale))
        }
    }

    @ViewBuilder private var preview: some View {
        switch model.output {
        case let .picture(image, _):
            Image(uiImage: image).resizable().modifier(PreviewFrame(ratio: image.size.width / image.size.height))
        case let .movie(url):
            LoopingVideo(url: url).modifier(PreviewFrame(ratio: RecapMovie.size.width / RecapMovie.size.height))
        case nil:
            if model.hasFailed {
                VStack(spacing: 12) {
                    Text("Hazırlanamadı").font(.rounded(17, .bold)).foregroundStyle(Color.ink)
                    Button("Yeniden dene") { attempt += 1 }.buttonStyle(QuietButtonStyle())
                }
            } else {
                VStack(spacing: 14) {
                    ProgressView().tint(.gold).controlSize(.large)
                    if model.format == .video {
                        Text("Küreler fanusa düşüyor").font(.rounded(15)).foregroundStyle(Color.muted)
                        ProgressView(value: model.progress).tint(.gold).frame(width: 160)
                    }
                }
            }
        }
    }

    @ViewBuilder private var share: some View {
        switch model.output {
        case let .picture(image, url):
            ShareLink(item: SharePicture(url: url), preview: SharePreview(model.summary.title, image: Image(uiImage: image))) { Text("Paylaş") }
                .buttonStyle(GoldButtonStyle())
                .accessibilityIdentifier("share-ready")
        case let .movie(url):
            ShareLink(item: ShareMovie(url: url), preview: SharePreview(model.summary.title)) { Text("Paylaş") }
                .buttonStyle(GoldButtonStyle())
                .accessibilityIdentifier("share-ready")
        case nil:
            Color.clear
        }
    }
}

private struct PreviewFrame: ViewModifier {
    let ratio: CGFloat

    func body(content: Content) -> some View {
        content
            .aspectRatio(ratio, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(.white.opacity(0.12)))
            .accessibilityElement(children: .ignore)
            .accessibilityIdentifier("share-preview")
            .accessibilityLabel(Text("Paylaşım önizlemesi"))
    }
}

/// Sessiz ve kesintisiz dönen video.
private struct LoopingVideo: UIViewRepresentable {
    let url: URL

    final class PlayerView: UIView {
        override static var layerClass: AnyClass { AVPlayerLayer.self }
        private var looper: AVPlayerLooper?

        func play(_ url: URL) {
            let player = AVQueuePlayer()
            player.isMuted = true
            looper = AVPlayerLooper(player: player, templateItem: AVPlayerItem(url: url))
            (layer as? AVPlayerLayer)?.player = player
            player.play()
        }
    }

    func makeUIView(context: Context) -> PlayerView {
        let view = PlayerView()
        view.play(url)
        return view
    }

    func updateUIView(_ view: PlayerView, context: Context) {}
}
