import OpaliaCore
import SwiftUI

/// Ceviz raf: üstünde şişeler, ön kenarında kâğıt etiketlere yazılmış adları.
struct ShelfTier<Item: Identifiable, Bottle: View>: View {
    let items: [Item]
    let columns: Int
    let bottleWidth: CGFloat
    /// Tahtanın iki ucunda şişesiz kalan pay.
    var inset: CGFloat = 0
    var wood = Color.white
    let title: (Item) -> String
    /// Şişenin rafa düşen ışığı; şişe yerinde değilse `nil`.
    let glow: (Item) -> Color?
    @ViewBuilder let bottle: (Item) -> Bottle

    var body: some View {
        let metrics = ShelfMetrics(bottleWidth: bottleWidth)
        VStack(spacing: 0) {
            row { _, item in bottle(item) }.padding(.horizontal, inset).zIndex(1)
            ZStack(alignment: .top) {
                ShelfBoard(metrics: metrics, wood: wood)
                row { _, item in if let color = glow(item) { footprint(color, metrics) } }.padding(.horizontal, inset)
                row { index, item in PaperLabel(text: title(item), index: index).opacity(glow(item) == nil ? 0.62 : 1) }
                    .frame(height: ShelfMetrics.faceHeight)
                    .padding(.top, metrics.topHeight)
                    .padding(.horizontal, inset)
            }
            .frame(height: metrics.height)
            .padding(.top, -metrics.overlap)
        }
    }

    /// Şişenin raftaki gölgesi ve içinden geçen renkli ışık.
    private func footprint(_ color: Color, _ metrics: ShelfMetrics) -> some View {
        ZStack {
            Ellipse().fill(.black.opacity(0.55)).frame(width: bottleWidth * 0.8, height: metrics.topHeight * 0.62).blur(radius: 3)
            Ellipse().fill(color.opacity(0.42)).frame(width: bottleWidth * 0.84, height: metrics.topHeight * 0.6).blur(radius: 5).offset(y: metrics.topHeight * 0.12)
        }
        .padding(.top, metrics.topHeight * 0.3)
        .accessibilityHidden(true)
    }

    private func row<Cell: View>(@ViewBuilder _ cell: @escaping (Int, Item) -> Cell) -> some View {
        HStack(alignment: .bottom, spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in cell(index, item).frame(maxWidth: .infinity) }
            ForEach(0..<max(0, columns - items.count), id: \.self) { _ in Color.clear.frame(maxWidth: .infinity, maxHeight: 1) }
        }
    }
}

private struct ShelfBoard: View {
    let metrics: ShelfMetrics
    /// Cevizin üstüne çarpılan ton; beyaz, tahtayı olduğu gibi bırakır.
    let wood: Color
    @Environment(\.displayScale) private var scale

    var body: some View {
        GeometryReader { proxy in
            if proxy.size.width > 1 {
                Image(uiImage: SnapshotStudio.shared.shelf(metrics, width: proxy.size.width, scale: scale)).resizable().colorMultiply(wood)
            }
        }
        .shadow(color: .black.opacity(0.6), radius: 8, y: 8)
        .accessibilityHidden(true)
    }
}

/// Rafa elle yapıştırılmış gibi hafif eğik duran etiket.
private struct PaperLabel: View {
    let text: String
    let index: Int

    var body: some View {
        Text(text)
            .font(.rounded(11.5, .heavy))
            .foregroundStyle(Color(HexColor(0x2B2016)))
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(.horizontal, 4)
            .frame(height: 17)
            .background {
                RoundedRectangle(cornerRadius: 2)
                    .fill(LinearGradient(colors: [Color(HexColor(0xF3E8CF)), Color(HexColor(0xE0D0AE))], startPoint: .top, endPoint: .bottom))
                    .overlay(RoundedRectangle(cornerRadius: 2).strokeBorder(Color(HexColor(0xA98A55)).opacity(0.35)))
                    .shadow(color: .black.opacity(0.65), radius: 1.2, y: 1)
            }
            .padding(.horizontal, 1)
            .rotationEffect(.degrees([-1.1, 0.7, -0.4, 1.2, -0.8, 0.5][index % 6]))
    }
}
