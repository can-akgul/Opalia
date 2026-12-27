import Observation
import OpaliaCore
import SwiftUI

/// Masa takvimi: görünen ay, yaprak çevirme ve dönem özetleri.
@MainActor @Observable
final class CalendarViewModel {
    /// Yaprağın altında görünen ay.
    private(set) var month: MonthKey
    private(set) var isFlipping = false

    @ObservationIgnored let curl = PageCurl()
    @ObservationIgnored private let store: JournalStore
    @ObservationIgnored private let sound: SoundPlaying
    @ObservationIgnored private let haptics: HapticsPlaying
    @ObservationIgnored private var destination: MonthKey
    @ObservationIgnored private var direction = 1

    init(store: JournalStore, sound: SoundPlaying, haptics: HapticsPlaying) {
        self.store = store
        self.sound = sound
        self.haptics = haptics
        destination = store.today.monthKey
        month = store.today.monthKey
    }

    var journal: Journal { store.journal }
    var today: DayKey { store.today }

    func canTurn(_ direction: Int) -> Bool {
        let target = month + direction
        return target <= today.monthKey && target >= (journal.firstDay ?? today).monthKey
    }

    // MARK: Yaprak çevirme

    /// `makePage` istenen ayın yaprağını görüntüye çevirir.
    func beginTurn(_ direction: Int, makePage: (MonthKey) -> CGImage?) -> Bool {
        guard !isFlipping, canTurn(direction) else { return false }
        self.direction = direction
        destination = month + direction
        guard let page = makePage(direction > 0 ? month : destination), curl.load(page, progress: direction > 0 ? 0 : 1) else {
            month = destination
            return false
        }
        isFlipping = true
        // İleri çevirirken alttaki ay, yaprak üstünü örtünce değişir; arada boşluk görünmez.
        if direction > 0 { curl.onFirstFrame = { [weak self] in self.map { $0.month = $0.destination } } }
        sound.play(.rustle)
        return true
    }

    func drag(_ amount: Double) {
        curl.jump(to: direction > 0 ? amount : 1 - amount)
    }

    func endTurn(completed: Bool, duration: Double) {
        guard isFlipping else { return }
        let origin = destination + -direction
        curl.animate(to: completed == (direction > 0) ? 1 : 0, duration: UIAccessibility.isReduceMotionEnabled ? 0.01 : duration) { [weak self] in
            guard let self else { return }
            month = completed ? destination : origin
            isFlipping = false
            if completed {
                sound.play(.clink(volume: 0.03, pitch: 3200))
                haptics.tap(0.5)
            }
        }
    }

    func turn(_ direction: Int, makePage: (MonthKey) -> CGImage?) {
        if beginTurn(direction, makePage: makePage) { endTurn(completed: true, duration: 0.85) }
    }

    // MARK: Özetler

    /// Bu ay için içinde bulunulan hafta, geçmiş aylar için ayın son haftası.
    private var weekAnchor: DayKey { month == today.monthKey ? today : month.last }

    var weekSummary: PeriodSummary? {
        guard let summary = journal.weekSummary(containing: weekAnchor) else { return nil }
        let week = weekAnchor.week
        return PeriodSummary(kind: .week, period: "\(week.lowerBound.shortName) – \(week.upperBound.shortName)", summary: summary, looks: journal.records(in: week).map(\.look))
    }

    var monthSummary: PeriodSummary? {
        guard let summary = journal.monthSummary(month) else { return nil }
        return PeriodSummary(kind: .month, period: month.title, summary: summary, looks: journal.records(in: month.days).map(\.look))
    }
}
