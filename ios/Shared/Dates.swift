import Foundation
import OpaliaCore

extension Locale {
    /// Uygulamanın dili (Türkçe ya da İngilizce) ve telefonun bölgesi. Telefon başka bir dildeyse
    /// tarih ve yüzdeler de metinler gibi İngilizce yazılır.
    static let app: Locale = {
        var parts = Locale.Components(locale: .current)
        parts.languageComponents = Locale.Language.Components(identifier: Bundle.main.preferredLocalizations.first ?? "en")
        return Locale(components: parts)
    }()
}

extension DayKey {
    /// "27 Aralık"
    var dayAndMonth: String { date.formatted(.dateTime.locale(.app).day().month(.wide)) }
    var weekdayName: String { date.formatted(.dateTime.locale(.app).weekday(.wide)).capitalized(with: .app) }
    var longName: String { date.formatted(.dateTime.locale(.app).day().month(.wide).weekday(.wide)) }
    var shortName: String { date.formatted(.dateTime.locale(.app).day().month(.abbreviated)) }

    /// Pazartesiden başlayan kısa gün adları.
    static let weekdayInitials: [String] = {
        let monday = DayKey(year: 2024, month: 1, day: 1)
        return (0..<7).map { (monday + $0).date.formatted(.dateTime.locale(.app).weekday(.abbreviated)) }
    }()
}

extension MonthKey {
    var name: String { first.date.formatted(.dateTime.locale(.app).month(.wide)).capitalized(with: .app) }
    var shortName: String { first.date.formatted(.dateTime.locale(.app).month(.abbreviated)).capitalized(with: .app) }
    var title: String { "\(name) \(String(year))" }
}
