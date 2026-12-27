import Observation
import OpaliaCore

enum PairingState: Equatable {
    /// Bu sürümde sunucu bağlantısı yok.
    case unavailable
    case unpaired(code: String)
    case paired(Pair)

    struct Pair: Equatable {
        var dayCount: Int
        var sharedStreak: Int
        /// Partnerin bugünkü küresi; henüz doldurmadıysa `nil`.
        var partnerToday: PartnerPayload?
    }
}

/// Eşleşme arka ucu. iCloud (CloudKit) sürümü, geliştirici hesabı bağlanınca bu protokolü uygulayacak.
@MainActor
protocol PairingService: AnyObject {
    var state: PairingState { get }
    /// Kod geçersizse `false` döner.
    func join(code: String) async -> Bool
    func share(_ payload: PartnerPayload?) async
    func sendLight() async
}

@MainActor @Observable
final class UnavailablePairing: PairingService {
    let state = PairingState.unavailable
    func join(code: String) async -> Bool { false }
    func share(_ payload: PartnerPayload?) async {}
    func sendLight() async {}
}

/// Tanıtım ve ekran görüntüleri için sabit durumlu eşleşme.
@MainActor @Observable
final class DemoPairing: PairingService {
    private(set) var state: PairingState
    private let pair: PairingState

    init(today: DayKey, isPaired: Bool, partnerHasPoured: Bool) {
        let mix = [(Emotion.love, 0.45), (.focus, 0.33), (.tired, 0.22)].map { ColorShare(potionID: $0.0.rawValue, name: "", color: $0.0.color, ratio: $0.1) }
        let record = DayRecord(day: today, look: OrbLook(seed: 4412, mix: mix))
        pair = .paired(.init(dayCount: 42, sharedStreak: 8, partnerToday: partnerHasPoured ? PartnerPayload(sharing: record) : nil))
        state = isPaired ? pair : .unpaired(code: "A7K-92M")
    }

    func join(code: String) async -> Bool {
        state = pair
        return true
    }

    func share(_ payload: PartnerPayload?) async {}
    func sendLight() async {}
}
