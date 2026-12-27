import OpaliaCore
import SwiftUI

/// Günlerin küreleri sarmal çizerek merkezde tek küreye dönüşür, ardından paylaşılabilir.
struct SummaryView: View {
    let summary: PeriodSummary
    let sound: SoundPlaying
    let haptics: HapticsPlaying
    let onClose: () -> Void

    @State private var isRevealed = false
    @State private var isSharing = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.opacity(0.92).ignoresSafeArea()
            Group {
                if isSharing { ShareStudio(summary: summary) } else { merge }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            RoundButton(icon: "xmark", label: "Kapat", action: onClose)
                .padding(.trailing, 18)
                .padding(.top, 8)
                .accessibilityIdentifier("close-summary")
        }
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape, onClose)
        .task {
            if !reduceMotion {
                try? await Task.sleep(for: .seconds(1.55))
                guard !Task.isCancelled else { return }
                sound.play(.chime)
            }
            haptics.success()
            withAnimation(.easeOut(duration: 0.5)) { isRevealed = true }
        }
    }

    private var merge: some View {
        VStack(spacing: 22) {
            MergeAnimation(summary: summary, isStill: reduceMotion).frame(width: 340, height: 340)
            VStack(spacing: 16) {
                VStack(spacing: 4) {
                    Text(summary.title).font(.rounded(28, .heavy)).foregroundStyle(Color.ink).accessibilityAddTraits(.isHeader)
                    Text("\(summary.period), \(summary.summary.dayCount) gün").font(.rounded(16)).foregroundStyle(Color.muted)
                }
                MixLegend(mix: summary.summary.shares, rest: summary.summary.rest).foregroundStyle(Color.ink)
                Button("Paylaş") { withAnimation(.snappy) { isSharing = true } }
                    .buttonStyle(GoldButtonStyle())
                    .frame(maxWidth: 220)
                    .padding(.top, 6)
                    .accessibilityIdentifier("share")
            }
            .opacity(isRevealed ? 1 : 0)
        }
        .padding(.horizontal, 24)
    }
}

private struct MergeAnimation: View {
    let summary: PeriodSummary
    let isStill: Bool
    @State private var start = Date.now
    @State private var isFinished = false
    @Environment(\.displayScale) private var scale

    /// Uzun aylarda en fazla kırk küre uçar.
    private var flying: [OrbLook] {
        let step = max(1, Int((Double(summary.looks.count) / 40).rounded(.up)))
        return summary.looks.enumerated().filter { $0.offset % step == 0 }.map(\.element)
    }

    var body: some View {
        let small = flying.map { Image(uiImage: SnapshotStudio.shared.orb($0, size: 44, scale: scale)) }
        let big = Image(uiImage: SnapshotStudio.shared.orb(summary.summary.look, size: 230, scale: scale))
        TimelineView(.animation(paused: isFinished || isStill)) { timeline in
            let time = isStill || isFinished ? 9 : timeline.date.timeIntervalSince(start)
            Canvas { context, size in draw(&context, size, time, small, big) }
        }
        .accessibilityHidden(true)
        .task {
            start = .now
            try? await Task.sleep(for: .seconds(2.6))
            isFinished = true
        }
    }

    private func draw(_ context: inout GraphicsContext, _ size: CGSize, _ time: Double, _ small: [Image], _ big: Image) {
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let growth = min(1, max(0, (time - 1.35) / 0.75))
        if growth > 0 {
            // Birleşen küre hafif taşıp yerine oturur.
            let side = 230 * (growth < 1 ? 1 - pow(1 - growth, 3) * cos(growth * 7) : 1)
            context.drawLayer { layer in
                layer.translateBy(x: center.x, y: center.y)
                layer.rotate(by: .radians((1 - growth) * 1.6))
                layer.opacity = min(1, growth * 2.5)
                layer.draw(big, in: CGRect(x: -side / 2, y: -side / 2, width: side, height: side))
            }
        }
        for (index, image) in small.enumerated() {
            let position = Double(index) / Double(small.count), k = min(1, max(0, (time - position * 0.55) / 1.25)), pull = k * k * k
            guard k < 1 else { continue }
            let angle = Double(index) * 2.399 + pull * 6.5
            let radius = (60 + 92 * (position + 0.5 / Double(small.count)).squareRoot()) * (1 - pull), side = 42 * (1 - pull * 0.55)
            context.draw(image, in: CGRect(x: center.x + cos(angle) * radius - side / 2, y: center.y + sin(angle) * radius - side / 2, width: side, height: side))
        }
    }
}
