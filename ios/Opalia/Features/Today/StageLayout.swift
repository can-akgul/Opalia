import CoreGraphics

/// Kürenin ekrandaki yeri. Hem Metal sahnesi hem SwiftUI katmanı aynı hesabı kullanır.
struct StageLayout: Equatable {
    /// Kürenin yerleşebileceği alan, ekran koordinatlarında.
    var area = CGRect.zero
    /// Raf kapalı: küre ortada, ağzı kapalı durur.
    var isResting = false
    /// Alttan açılan panelin üst kenarı.
    var panelTop: CGFloat?
    /// Doluysa ilk açılış soruluyordur: küre küçülüp soruların üstünde durur. Değeri ekranın yüksekliğidir.
    var welcomeHeight: CGFloat?

    struct Orb: Equatable {
        var center = CGPoint.zero
        var radius: CGFloat = 0
    }

    var orb: Orb {
        guard area.width > 0 else { return Orb() }
        if let height = welcomeHeight { return Orb(center: CGPoint(x: area.midX, y: height * 0.215), radius: min(96, height * 0.11)) }
        let top: CGFloat = isResting ? 10 : min(84, area.height * 0.22)
        let bottom = isResting ? panelTop.map { $0 - area.minY - 24 } ?? area.height - 54 : area.height - 54
        let room = max(60, bottom - top), radius = min(area.width * 0.31, room / 2)
        let y = isResting ? top + room / 2 : top + radius + max(0, room - 2 * radius) * 0.45
        return Orb(center: CGPoint(x: area.midX, y: area.minY + y), radius: radius)
    }
}
