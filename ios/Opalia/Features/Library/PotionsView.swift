import OpaliaCore
import SwiftUI

/// Katlı iksir rafı. Hazır paletler üstteki düğmeden, ayrı bir panelde açılır.
struct PotionsView: View {
    @State var model: PotionShelfViewModel
    let router: AppRouter
    private let bottleWidth: CGFloat = 64

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                HStack(spacing: 10) {
                    paletteButton
                    newButton
                }
                tiers
            }
            .padding(.horizontal, 14)
            .padding(.top, 16)
            .padding(.bottom, 120)
        }
        .scrollIndicators(.hidden)
        .edgeFade(top: 10, bottom: 104)
    }

    private var paletteButton: some View {
        Button { router.panel = .palettes } label: {
            HStack(spacing: 10) {
                HStack(spacing: -6) {
                    ForEach([Emotion.joy, .love, .focus, .peace], id: \.self) { ColorBead(color: Color(model.theme.apply(to: $0.color)), size: 20) }
                }
                Text(model.theme.name).font(.rounded(15, .bold)).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.8)
                Spacer(minLength: 0)
                Image(systemName: "chevron.up.chevron.down").font(.system(size: 12, weight: .bold)).foregroundStyle(Color.muted)
            }
            .padding(.horizontal, 14)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(Color.field, in: Capsule())
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityLabel(Text("Hazır paletler"))
        .accessibilityValue(Text(model.theme.name))
        .accessibilityIdentifier("open-palettes")
    }

    private var newButton: some View {
        Button { router.panel = .potion(nil) } label: {
            Label("Yeni iksir", systemImage: "plus").font(.rounded(15, .bold)).foregroundStyle(Color.gold).padding(.horizontal, 16).frame(minHeight: 48)
                .background(Color.field, in: Capsule())
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityIdentifier("new-potion")
    }

    private var tiers: some View {
        let potions = model.potions
        return VStack(spacing: 18) {
            ForEach(Array(stride(from: 0, to: potions.count, by: 4)), id: \.self) { start in
                ShelfTier(items: Array(potions[start..<min(potions.count, start + 4)]), columns: 4, bottleWidth: bottleWidth, title: \.name, glow: { $0.isHidden ? nil : Color($0.color) }) { potion in
                    Button { router.panel = .potion(potion.id) } label: { BottleImage(color: potion.color, shape: potion.shape, width: bottleWidth).opacity(potion.isHidden ? 0.35 : 1) }
                        .buttonStyle(PressScaleStyle())
                        .accessibilityLabel(Text("\(potion.name) iksirini düzenle"))
                        .accessibilityIdentifier("potion-\(potion.id)")
                }
            }
        }
    }
}
