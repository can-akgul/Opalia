import OpaliaCore
import SwiftUI

/// Cam raf: üstünde şişeler, altında adları.
struct ShelfTier<Item: Identifiable, Bottle: View>: View {
    let items: [Item]
    let columns: Int
    let title: (Item) -> String
    let glow: (Item) -> Color?
    @ViewBuilder let bottle: (Item) -> Bottle

    var body: some View {
        VStack(spacing: 0) {
            row { item in bottle(item) }
            ZStack(alignment: .top) {
                row { item in
                    Ellipse().fill((glow(item) ?? .clear).opacity(0.42)).frame(width: 52, height: 15).blur(radius: 8).offset(y: -9)
                }
                ShelfSlab()
            }
            .frame(height: 6)
            row { item in
                Text(title(item))
                    .font(.rounded(13, .bold))
                    .foregroundStyle(Color.ink.opacity(0.88))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .frame(maxWidth: .infinity, minHeight: 20)
            }
            .padding(.top, 2)
        }
    }

    private func row<Cell: View>(@ViewBuilder _ cell: @escaping (Item) -> Cell) -> some View {
        HStack(alignment: .bottom, spacing: 0) {
            ForEach(items) { item in cell(item).frame(maxWidth: .infinity) }
            ForEach(0..<max(0, columns - items.count), id: \.self) { _ in Color.clear.frame(maxWidth: .infinity, maxHeight: 1) }
        }
        .padding(.horizontal, 6)
    }
}

private struct ShelfSlab: View {
    var body: some View {
        UnevenRoundedRectangle(bottomLeadingRadius: 4, bottomTrailingRadius: 4)
            .fill(LinearGradient(colors: [.white.opacity(0.62), .white.opacity(0.18)], startPoint: .top, endPoint: .bottom))
            .shadow(color: .black.opacity(0.5), radius: 7, y: 6)
            .background(alignment: .bottom) {
                Trapezoid().fill(LinearGradient(colors: [.white.opacity(0.05), .white.opacity(0.20)], startPoint: .top, endPoint: .bottom))
                    .frame(height: 13).offset(y: -6)
            }
            .accessibilityHidden(true)
    }
}

private struct Trapezoid: Shape {
    func path(in rect: CGRect) -> Path {
        let inset = rect.width * 0.05
        return Path { path in
            path.addLines([CGPoint(x: rect.minX + inset, y: rect.minY), CGPoint(x: rect.maxX - inset, y: rect.minY),
                           CGPoint(x: rect.maxX, y: rect.maxY), CGPoint(x: rect.minX, y: rect.maxY)])
            path.closeSubpath()
        }
    }
}
