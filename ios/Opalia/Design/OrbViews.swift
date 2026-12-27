import OpaliaCore
import SwiftUI

/// Duran küre. `look` yoksa boş cam çizilir.
struct OrbImage: View {
    let look: OrbLook?
    let size: CGFloat
    @Environment(\.displayScale) private var scale

    var body: some View {
        Image(uiImage: SnapshotStudio.shared.orb(look, size: size, scale: scale))
            .resizable()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

struct BottleImage: View {
    let color: HexColor
    let shape: BottleShape
    let width: CGFloat
    @Environment(\.displayScale) private var scale

    static func height(for width: CGFloat) -> CGFloat { width * CGFloat(BottleFrame.shelfHalf.y / BottleFrame.shelfHalf.x) }

    var body: some View {
        Image(uiImage: SnapshotStudio.shared.bottle(color, shape: shape, width: width, scale: scale))
            .resizable()
            .frame(width: width, height: Self.height(for: width))
            .accessibilityHidden(true)
    }
}

/// Parlak renk noktası
struct ColorBead: View {
    let color: Color
    var size: CGFloat = 13

    var body: some View {
        Circle().fill(color)
            .overlay(Circle().fill(RadialGradient(colors: [.white.opacity(0.85), .clear], center: UnitPoint(x: 0.34, y: 0.28), startRadius: 0, endRadius: size * 0.42)))
            .overlay(Circle().fill(RadialGradient(colors: [.clear, .black.opacity(0.32)], center: UnitPoint(x: 0.42, y: 0.38), startRadius: size * 0.25, endRadius: size * 0.62)))
            .frame(width: size, height: size)
    }
}

/// Renklerin adı ve yüzdesi: "Neşe %45". Dönem özetinde kalan pay "Diğer" olur.
struct MixLegend: View {
    let mix: [ColorShare]
    var rest = 0.0
    var highlighted: Int?

    var body: some View {
        let percents = mix.percents, other = rest > 0.004 ? max(0, 100 - percents.reduce(0, +)) : 0
        FlowLayout(spacing: 14, lineSpacing: 4, alignment: .center) {
            ForEach(Array(mix.enumerated()), id: \.offset) { index, share in
                entry(share.name, percents[index], Color(share.color)).opacity(highlighted == nil || highlighted == index ? 1 : 0.5)
            }
            if other > 0 { entry(String(localized: "Diğer"), other, .muted) }
        }
        .font(.rounded(15, .bold))
    }

    private func entry(_ name: String, _ percent: Int, _ color: Color) -> some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 9, height: 9)
            Text(verbatim: "\(name) \(percent.percentText)")
        }
        .accessibilityElement(children: .combine)
    }
}

extension Int {
    /// Türkçede %45, İngilizcede 45%
    var percentText: String { (Double(self) / 100).formatted(.percent.precision(.fractionLength(0)).locale(.app)) }
}

/// Satıra sığmayan öğeleri alta geçirir.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8
    var lineSpacing: CGFloat = 8
    var alignment: HorizontalAlignment = .leading

    private func lines(_ width: CGFloat, _ subviews: Subviews) -> [(range: Range<Int>, size: CGSize)] {
        var lines: [(Range<Int>, CGSize)] = []
        var start = 0, line = CGSize.zero
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            let extended = line.width + (index > start ? spacing : 0) + size.width
            if index > start, extended > width {
                lines.append((start..<index, line))
                start = index
                line = size
            } else {
                line = CGSize(width: extended, height: max(line.height, size.height))
            }
        }
        if start < subviews.count { lines.append((start..<subviews.count, line)) }
        return lines
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let lines = lines(proposal.width ?? .infinity, subviews)
        let height = lines.reduce(0) { $0 + $1.size.height } + lineSpacing * CGFloat(max(0, lines.count - 1))
        let widest = lines.map(\.size.width).max() ?? 0
        return CGSize(width: alignment == .leading ? widest : max(widest, proposal.width.map { $0.isFinite ? $0 : widest } ?? widest), height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for line in lines(bounds.width, subviews) {
            var x = alignment == .leading ? bounds.minX : bounds.midX - line.size.width / 2
            for index in line.range {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: x, y: y + (line.size.height - size.height) / 2), proposal: .unspecified)
                x += size.width + spacing
            }
            y += line.size.height + lineSpacing
        }
    }
}
