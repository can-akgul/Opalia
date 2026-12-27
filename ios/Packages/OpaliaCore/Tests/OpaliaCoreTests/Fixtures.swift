import Foundation
@testable import OpaliaCore

/// Testlerin ortak örnek verisi.
enum Fixture {
    /// Pazar
    static let today = DayKey(year: 2026, month: 12, day: 27)

    static func mix(_ emotions: [(Emotion, Double)]) -> [ColorShare] {
        emotions.map { ColorShare(potionID: $0.rawValue, name: $0.rawValue, color: $0.color, ratio: $1) }
    }

    static func record(_ day: DayKey = today, _ emotions: [(Emotion, Double)] = [(.joy, 1)]) -> DayRecord {
        DayRecord(day: day, look: OrbLook(seed: day.orbSeed, mix: mix(emotions)))
    }

    /// `offsets`: bugünden kaç gün önce.
    static func journal(daysAgo offsets: some Sequence<Int>) -> Journal { Journal(records: offsets.map { record(today - $0) }) }
}
