import Foundation

/// Dönem özeti: her gün eşit ağırlıkta, kürede en baskın dört duygu.
public struct OrbSummary: Hashable, Sendable {
    public let look: OrbLook
    /// Baskın renklerin dönem içindeki gerçek payları; toplamı 1'den küçük olabilir.
    public let shares: [ColorShare]
    public let rest: Double
    public let dayCount: Int
}

/// Kayıtlı günler üzerindeki tüm hesaplar. Depolama ve görünümden habersizdir.
public struct Journal: Sendable {
    public private(set) var days: [DayKey: DayRecord]

    public init(records: [DayRecord] = []) {
        days = Dictionary(records.map { ($0.day, $0) }, uniquingKeysWith: { $1 })
    }

    public subscript(day: DayKey) -> DayRecord? { days[day] }
    public var isEmpty: Bool { days.isEmpty }
    public var count: Int { days.count }
    public var firstDay: DayKey? { days.keys.min() }
    public var all: [DayRecord] { days.values.sorted { $0.day < $1.day } }

    public mutating func save(_ record: DayRecord) { days[record.day] = record }
    public mutating func delete(_ day: DayKey) { days[day] = nil }

    public func records(in range: ClosedRange<DayKey>) -> [DayRecord] {
        (range.lowerBound.number...range.upperBound.number).compactMap { days[DayKey(number: $0)] }
    }

    public func records(year: Int) -> [DayRecord] {
        records(in: DayKey(year: year, month: 1, day: 1)...DayKey(year: year, month: 12, day: 31))
    }

    // MARK: Özet

    public static func summary(of records: [DayRecord], seed: UInt32) -> OrbSummary? {
        guard !records.isEmpty else { return nil }
        var totals: [String: ColorShare] = [:]
        for record in records {
            for part in record.look.mix {
                let ratio = part.ratio / Double(records.count)
                // Ad ve renk için en son kullanılan hali geçerlidir.
                totals[part.potionID] = ColorShare(potionID: part.potionID, name: part.name, color: part.color, ratio: ratio + (totals[part.potionID]?.ratio ?? 0))
            }
        }
        let ranked = totals.values.sorted { ($0.ratio, $1.potionID) > ($1.ratio, $0.potionID) }
        let top = Array(ranked.prefix(4)), sum = top.reduce(0) { $0 + $1.ratio }
        guard sum > 0 else { return nil }
        let mix = top.map { ColorShare(potionID: $0.potionID, name: $0.name, color: $0.color, ratio: $0.ratio / sum) }
        return OrbSummary(look: OrbLook(seed: seed, mix: mix), shares: top, rest: max(0, 1 - sum), dayCount: records.count)
    }

    public func weekSummary(containing day: DayKey) -> OrbSummary? {
        Self.summary(of: records(in: day.week), seed: day.monday.orbSeed)
    }

    public func monthSummary(_ month: MonthKey) -> OrbSummary? {
        Self.summary(of: records(in: month.days), seed: month.first.orbSeed &+ 7)
    }

    // MARK: Seri

    /// Haftada bir boş gün affedilir; bugün henüz boşsa seri bozulmaz.
    public func streak(today: DayKey) -> Int {
        guard let first = firstDay else { return 0 }
        var count = 0
        var forgivenWeek: DayKey?
        var day = today
        while day >= first {
            if days[day] != nil {
                count += 1
            } else if day != today {
                if forgivenWeek == day.monday { break }
                forgivenWeek = day.monday
            }
            day = day - 1
        }
        return count
    }

    public func bestStreak(today: DayKey) -> Int {
        guard let first = firstDay, first <= today else { return 0 }
        // `sinceGap`: son boş günden beri dolan günler. Haftanın ikinci boş gününde seri sıfırlanmaz, ilk boşluğun ardından başlar.
        var run = 0, sinceGap = 0, best = 0
        var forgivenWeek: DayKey?
        for number in first.number...today.number {
            let day = DayKey(number: number)
            if days[day] != nil {
                run += 1
                sinceGap += 1
                best = max(best, run)
            } else if day != today {
                if forgivenWeek == day.monday { run = sinceGap }
                sinceGap = 0
                forgivenWeek = day.monday
            }
        }
        return best
    }

    /// Bu haftanın affedilen boş günü duruyor mu?
    public func hasRestDay(today: DayKey) -> Bool {
        guard let first = firstDay else { return true }
        return (today.monday.number..<today.number).allSatisfy { DayKey(number: $0) < first || days[DayKey(number: $0)] != nil }
    }
}
