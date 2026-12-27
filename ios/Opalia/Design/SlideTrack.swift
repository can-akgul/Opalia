import CoreGraphics

/// Yan yana duran seçeneklerin yerleri ve üstlerinde kayan kapsülün hesabı.
struct SlideTrack: Equatable {
    /// Soldan sağa
    var slots: [CGRect]

    /// Merkezi `x`te duran kapsül. İki seçeneğin arasındayken genişliği de ikisinin arasındadır.
    func thumb(at x: CGFloat) -> CGRect? {
        guard let first = slots.first, let last = slots.last else { return nil }
        let x = min(last.midX, max(first.midX, x))
        guard let right = slots.firstIndex(where: { $0.midX >= x }), right > 0 else { return first }
        let a = slots[right - 1], b = slots[right], t = (x - a.midX) / max(1, b.midX - a.midX)
        let width = a.width + (b.width - a.width) * t
        return CGRect(x: x - width / 2, y: a.minY, width: width, height: a.height)
    }

    func nearest(to x: CGFloat) -> Int? {
        slots.indices.min { abs(slots[$0].midX - x) < abs(slots[$1].midX - x) }
    }

    /// Bırakılınca seçilecek yer. Hızlı bir itiş en çok bir seçenek öteye taşır.
    func landing(from x: CGFloat, predicted: CGFloat) -> Int? {
        guard let here = nearest(to: x), let there = nearest(to: predicted) else { return nil }
        return min(here + 1, max(here - 1, there))
    }
}
