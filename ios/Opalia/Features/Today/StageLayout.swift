import CoreGraphics

/// Kürenin ekrandaki yeri. Hem Metal sahnesi hem SwiftUI katmanı aynı hesabı kullanır.
struct StageLayout: Equatable {
    /// Kürenin yerleşebileceği alan, ekran koordinatlarında.
    var area = CGRect.zero
    var isDone = false
    /// Alttan açılan panelin üst kenarı.
    var panelTop: CGFloat?

    struct Orb: Equatable {
        var center = CGPoint.zero
        var radius: CGFloat = 0
    }

    var orb: Orb {
        guard area.width > 0 else { return Orb() }
        let top: CGFloat = isDone ? 10 : min(84, area.height * 0.22)
        let bottom = isDone ? panelTop.map { $0 - area.minY - 24 } ?? area.height - 54 : area.height - 54
        let room = max(60, bottom - top), radius = min(area.width * 0.31, room / 2)
        let y = isDone ? top + room / 2 : top + radius + max(0, room - 2 * radius) * 0.45
        return Orb(center: CGPoint(x: area.midX, y: area.minY + y), radius: radius)
    }
}
