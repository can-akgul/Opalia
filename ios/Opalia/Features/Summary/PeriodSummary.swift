import OpaliaCore

/// Haftanın, ayın ya da yılın küresi ve onu oluşturan günler.
struct PeriodSummary: Identifiable, Equatable {
    enum Kind { case week, month, year }

    let kind: Kind
    let period: String
    let summary: OrbSummary
    /// Gün sırasıyla
    let looks: [OrbLook]

    var id: String { period }
    var title: String {
        switch kind {
        case .week: String(localized: "Haftanın Küresi")
        case .month: String(localized: "Ayın Küresi")
        case .year: String(localized: "Yılın Küresi")
        }
    }

    static func week(containing day: DayKey, in journal: Journal) -> PeriodSummary? {
        journal.weekSummary(containing: day).map {
            PeriodSummary(kind: .week, period: "\(day.week.lowerBound.shortName) – \(day.week.upperBound.shortName)", summary: $0, looks: journal.records(in: day.week).map(\.look))
        }
    }

    static func month(_ month: MonthKey, in journal: Journal) -> PeriodSummary? {
        journal.monthSummary(month).map { PeriodSummary(kind: .month, period: month.title, summary: $0, looks: journal.records(in: month.days).map(\.look)) }
    }

    static func year(_ year: Int, in journal: Journal) -> PeriodSummary? {
        journal.yearSummary(year).map { PeriodSummary(kind: .year, period: String(year), summary: $0, looks: journal.records(year: year).map(\.look)) }
    }
}
