import OpaliaCore
@testable import Opalia

/// Partnere giden her şeyi tutar.
@MainActor
final class PairingMock: PairingService {
    static let validCode = "A7K-92M"

    var state = PairingState.unpaired(code: "Q2W-4ER")
    private(set) var shared: [PartnerPayload?] = []
    private(set) var lightCount = 0

    func join(code: String) async -> Bool {
        guard code == Self.validCode else { return false }
        state = .paired(.init(dayCount: 1, sharedStreak: 0, partnerToday: nil))
        return true
    }

    func share(_ payload: PartnerPayload?) async { shared.append(payload) }
    func sendLight() async { lightCount += 1 }
}

/// Bildirim merkezinin yerine geçer; `pending` kurulu olan tek hatırlatmadır.
@MainActor
final class ReminderMock: ReminderScheduling {
    var onOpen: () -> Void = {}
    var isAllowed = true
    private(set) var pending: Int?
    private(set) var requests: [Int] = []

    func schedule(minute: Int) async -> Bool {
        await Task.yield() // Gerçekte izin penceresi burada bekletir.
        requests.append(minute)
        if isAllowed { pending = minute }
        return isAllowed
    }

    func cancel() { pending = nil }
}

/// Elle ilerletilen saat.
final class TestClock {
    var today: DayKey
    init(_ today: DayKey) { self.today = today }
}
