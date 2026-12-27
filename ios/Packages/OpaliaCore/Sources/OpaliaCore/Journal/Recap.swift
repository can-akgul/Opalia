/// Biten bir ayın ya da yılın toplu küresi.
public enum Recap: Hashable, Sendable {
    case month(MonthKey)
    case year(Int)

    public var days: ClosedRange<DayKey> {
        switch self {
        case let .month(month): month.days
        case let .year(year): DayKey(year: year, month: 1, day: 1)...DayKey(year: year, month: 12, day: 31)
        }
    }

    /// Görüldü işareti için kalıcı ad: `2026-12` ya da `2026`.
    public var id: String {
        switch self {
        case let .month(month): String(month.first.description.prefix(7))
        case let .year(year): String(year)
        }
    }

    /// Birkaç küreyle özet çıkarılmaz.
    var minimumCount: Int {
        switch self {
        case .month: 3
        case .year: 20
        }
    }
}

extension Journal {
    /// Şu an önerilecek özet: dönemin son günü dolunca ya da sonraki ayın ilk haftasında. Yıl aydan önce gelir.
    public func recapDue(today: DayKey, seen: Set<String>) -> Recap? {
        let month = today.monthKey, isRecorded = self[today] != nil
        var candidates: [Recap] = []
        if today == month.last, isRecorded {
            if month.month == 12 { candidates.append(.year(month.year)) }
            candidates.append(.month(month))
        }
        if today.day <= 7 {
            if month.month == 1 { candidates.append(.year(month.year - 1)) }
            candidates.append(.month(month + -1))
        }
        return candidates.first { !seen.contains($0.id) && records(in: $0.days).count >= $0.minimumCount }
    }
}
