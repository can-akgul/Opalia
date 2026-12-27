import Observation
import OpaliaCore
import SwiftUI

/// Fanus: kapsam, dönem, yakınlaştırma ve seçili küre.
@MainActor @Observable
final class DomeViewModel {
    private(set) var records: [DayRecord] = []
    private(set) var selected: DayRecord?
    private(set) var isConstellation = false
    private(set) var isLoading = false
    private(set) var zoom: CGFloat = 1
    private(set) var month: MonthKey

    @ObservationIgnored let scene: DomeScene
    @ObservationIgnored private let store: JournalStore
    @ObservationIgnored private let sound: SoundPlaying
    @ObservationIgnored private let haptics: HapticsPlaying
    @ObservationIgnored private let motion: MotionSensing
    @ObservationIgnored private var arriving: DayRecord?
    @ObservationIgnored private var lastClink = ContinuousClock.now

    init(store: JournalStore, sound: SoundPlaying, haptics: HapticsPlaying, motion: MotionSensing) {
        self.store = store
        self.sound = sound
        self.haptics = haptics
        self.motion = motion
        month = store.today.monthKey
        scene = DomeScene(motion: motion)
        scene.onCollisions = { [weak self] in self?.collide($0) }
        scene.onLanding = { [weak self] in self?.land() }
    }

    // MARK: Dönem

    var scope: DomeScope {
        get { store.settings.domeScope }
        set {
            store.update { $0.domeScope = newValue }
        }
    }

    /// Değişince fanus yeniden doldurulur.
    var contentKey: [Int] { [DomeScope.allCases.firstIndex(of: scope) ?? 0, month.year, scope == .month ? month.month : 0, store.journal.count] }

    var periodTitle: String {
        switch scope {
        case .month: "\(month.shortName) \(String(month.year))"
        case .year: String(month.year)
        case .all: String(localized: "\(records.count) küre")
        }
    }

    var hint: LocalizedStringKey {
        if store.journal.isEmpty { return "İlk küreni döktüğünde evrenin dolmaya başlayacak" }
        return records.isEmpty && !isLoading ? "Bu dönemde küre yok" : "Bir küreye dokun, o günü gör"
    }

    private func target(_ direction: Int) -> MonthKey { month + (scope == .year ? direction * 12 : direction) }

    func canStep(_ direction: Int) -> Bool {
        let target = target(direction), first = (store.journal.firstDay ?? store.today).monthKey, last = store.today.monthKey
        return scope == .year ? (first.year...last.year).contains(target.year) : target >= first && target <= last
    }

    func step(_ direction: Int) { month = min(target(direction), store.today.monthKey) }

    func load() async {
        selected = nil
        arriving = nil
        isLoading = true
        let journal = store.journal
        let next: [DayRecord] = switch scope {
        case .month: journal.records(in: month.days)
        case .year: journal.records(year: month.year)
        case .all: Array(journal.all.suffix(1200)) // telefonun rahat taşıyacağı üst sınır
        }
        await scene.load(next)
        guard !Task.isCancelled else { return }
        records = next
        isLoading = false
        scene.isConstellation = isConstellation
        welcomeArrival()
    }

    /// Son kaydedilen küre, fanus ilk açıldığında tepeden düşer.
    private func welcomeArrival() {
        guard let day = store.arrival, let record = records.first(where: { $0.day == day }) else { return }
        store.arrival = nil
        arriving = record
        scene.drop(day)
    }

    private func land() {
        sound.play(.tick)
        haptics.tick()
        guard let arriving else { return }
        self.arriving = nil
        withAnimation(.spring(duration: 0.35)) { selected = arriving }
    }

    // MARK: Etkileşim

    func appear() { motion.start() }
    func disappear() { motion.stop() }

    func zoom(by factor: CGFloat) {
        zoom = min(2.4, max(0.75, zoom * factor))
        scene.zoom = Double(zoom)
    }

    func shake() {
        if isConstellation { toggleConstellation() }
        scene.shake()
        haptics.tap(1)
    }

    func toggleConstellation() {
        isConstellation.toggle()
        scene.isConstellation = isConstellation
        haptics.tap(0.5)
    }

    func select(at point: CGPoint) {
        guard let record = scene.pick(at: point) else { return }
        arriving = nil
        withAnimation(.spring(duration: 0.35)) { selected = record }
        sound.play(.clink(volume: 0.08, pitch: 2400))
        haptics.tap(0.6)
    }

    private func collide(_ hits: Int) {
        guard hits > 5, lastClink.duration(to: .now) > .milliseconds(85) else { return }
        lastClink = .now
        sound.play(.clink(volume: min(0.05, 0.008 * Float(hits)), pitch: .random(in: 1900...3800)))
        haptics.tap(min(0.5, Double(hits) * 0.03))
    }
}
