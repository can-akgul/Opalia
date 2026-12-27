import Metal
import OpaliaCore
import UIKit
import XCTest
@testable import Opalia

/// Uygulamanın sahte servislerle kurulmuş hali. Her test kendininkini oluşturur.
@MainActor
final class Bench {
    /// Pazar
    nonisolated static let today = DayKey(year: 2026, month: 12, day: 27)

    let clock: TestClock
    let storage: FakeStorage
    let sound = SoundSpy()
    let haptics = HapticsSpy()
    let motion = MotionStub()
    let pairing = PairingMock()
    let reminders = ReminderMock()
    let toaster = Toaster()
    let store: JournalStore
    private var time = 0.0

    init(storage: FakeStorage = FakeStorage()) {
        let clock = TestClock(Bench.today)
        self.clock = clock
        self.storage = storage
        store = JournalStore(journal: storage, settings: storage, photos: storage, now: { clock.today.date })
    }

    convenience init(_ records: [DayRecord]) { self.init(storage: FakeStorage(records: records)) }

    /// `offsets`: bugünden kaç gün önce.
    convenience init(daysAgo offsets: some Sequence<Int>) { self.init(offsets.map { Bench.record(Bench.today - $0) }) }

    // MARK: Örnek kayıt

    static func record(_ day: DayKey = today, _ emotions: [(Emotion, Double)] = [(.joy, 1)], note: String = "") -> DayRecord {
        let mix = emotions.map { ColorShare(potionID: $0.rawValue, name: $0.rawValue, color: $0.color, ratio: $1) }
        return DayRecord(day: day, look: OrbLook(seed: day.orbSeed, mix: mix), note: note)
    }

    // MARK: Ekran modelleri

    func makeToday() -> TodayViewModel {
        let model = TodayViewModel(store: store, sound: sound, haptics: haptics, motion: motion, pairing: pairing, toaster: toaster)
        model.scene.layout = StageLayout(area: CGRect(x: 0, y: 0, width: 390, height: 560))
        return model
    }

    func makeDay(_ day: DayKey = today) -> DayPanelViewModel { DayPanelViewModel(day: day, store: store, sound: sound, haptics: haptics, toaster: toaster) }
    func makeCalendar() -> CalendarViewModel { CalendarViewModel(store: store, sound: sound, haptics: haptics) }
    func makeDome() -> DomeViewModel { DomeViewModel(store: store, sound: sound, haptics: haptics, motion: motion) }
    func makePotions() -> PotionShelfViewModel { PotionShelfViewModel(store: store, sound: sound, haptics: haptics, toaster: toaster) }
    func makeEditor(_ id: String?) -> PotionEditorViewModel { PotionEditorViewModel(potionID: id, store: store, toaster: toaster) }
    func makeProfile() -> ProfileViewModel { ProfileViewModel(store: store, sound: sound, haptics: haptics, pairing: pairing, reminders: reminders, toaster: toaster) }

    // MARK: Kare

    /// Ekranı beklemeden, sabit adımlarla ilerletir. Çizim küçük bir dokuya gider.
    func run(_ seconds: Double, _ render: @MainActor (CanvasFrame, MTLRenderCommandEncoder) -> Void) {
        let size = CGSize(width: 390, height: 844), scale = 0.1
        _ = RenderEngine.shared.renderOffscreen(width: 39, height: 84, readable: false) { encoder in
            for _ in 0..<max(1, Int((seconds * 60).rounded())) {
                time += 1 / 60
                render(CanvasFrame(size: size, scale: scale, dt: 1 / 60, time: time), encoder)
            }
        }
    }

    /// Raftaki `index` numaralı şişeyi kaldırır, döker ve yerine bırakır.
    func pour(_ index: Int, into today: TodayViewModel, seconds: Double = 0.5) {
        today.press(today.potions[index], from: CGRect(x: 24, y: 640, width: 52, height: 90))
        run(0.25 + seconds, today.render)
        today.release()
        run(0.8, today.render)
    }
}

/// Arka plandaki işin sonucunu bekler.
@MainActor
func eventually(_ message: String = "", file: StaticString = #filePath, line: UInt = #line, _ condition: () -> Bool) async {
    for _ in 0..<400 where !condition() { try? await Task.sleep(for: .milliseconds(5)) }
    XCTAssertTrue(condition(), message, file: file, line: line)
}
