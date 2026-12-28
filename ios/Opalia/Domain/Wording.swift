import Foundation
import OpaliaCore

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
