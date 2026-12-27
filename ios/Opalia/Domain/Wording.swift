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

/// Çekirdekteki değerlerin ekranda görünen adları.
extension Emotion {
    var name: String {
        switch self {
        case .joy: String(localized: "Neşe")
        case .excitement: String(localized: "Heyecan")
        case .hope: String(localized: "Umut")
        case .love: String(localized: "Sevgi")
        case .pride: String(localized: "Gurur")
        case .peace: String(localized: "Huzur")
        case .focus: String(localized: "Odak")
        case .tired: String(localized: "Yorgun")
        case .longing: String(localized: "Özlem")
        case .sad: String(localized: "Üzgün")
        case .anxiety: String(localized: "Kaygı")
        case .anger: String(localized: "Öfke")
        }
    }

    var meaning: String {
        switch self {
        case .joy: String(localized: "Aydınlık, hafiflik, içten gelen gülüş")
        case .excitement: String(localized: "Yükselen nabız, sabırsız enerji")
        case .hope: String(localized: "Gün doğumu, usulca açılan ihtimal")
        case .love: String(localized: "Yakınlık, şefkat, sıcak bağ")
        case .pride: String(localized: "Başarmanın dik duruşu, kendine saygı")
        case .peace: String(localized: "Güven, dinginlik, yavaşlayan nefes")
        case .focus: String(localized: "Berrak zihin, akışta olma")
        case .tired: String(localized: "Ağırlaşan beden, sönen ışık")
        case .longing: String(localized: "Uzaktaki bir şeye bakmak, nostalji")
        case .sad: String(localized: "İçe çöken ağırlık, derin su")
        case .anxiety: String(localized: "Diken üstünde olma, ekşi bir huzursuzluk")
        case .anger: String(localized: "Isı, basınç, taşma noktası")
        }
    }
}

extension Potion {
    var name: String { customName ?? emotion?.name ?? "" }
}

extension PaletteTheme {
    var name: String {
        switch self {
        case .cosmic: String(localized: "Canlı Kozmik")
        case .pastel: String(localized: "Yumuşak Pastel")
        case .deepNight: String(localized: "Derin Gece")
        case .aurora: String(localized: "Kutup Işığı")
        case .sunset: String(localized: "Gün Batımı")
        }
    }
}

extension OrbTexture {
    var name: String {
        switch self {
        case .glass: String(localized: "Parlak Cam")
        case .frost: String(localized: "Buzlu Kristal")
        case .gold: String(localized: "Sıvı Altın")
        }
    }
}

extension Ambience {
    var name: String {
        switch self {
        case .rain: String(localized: "Hafif yağmur")
        case .ocean: String(localized: "Okyanus")
        case .forest: String(localized: "Gece ormanı")
        case .fireplace: String(localized: "Şömine")
        }
    }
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
