import OpaliaCore
import XCTest
@testable import Opalia

/// Biten yılın ve ayın küresi bir kez önerilir.
@MainActor
final class RecapViewModelTests: XCTestCase {
    /// 1 Ocak'ta açılan, aralığı dolu bir arşiv.
    private func newYear(_ storage: FakeStorage? = nil) -> (bench: Bench, recap: RecapViewModel) {
        let bench = storage.map { Bench(storage: $0) } ?? Bench(daysAgo: 0..<25)
        bench.clock.today = DayKey(year: 2027, month: 1, day: 1)
        bench.store.refreshToday()
        return (bench, RecapViewModel(store: bench.store, haptics: bench.haptics))
    }

    func testNothingIsOfferedInTheMiddleOfAMonth() {
        let bench = Bench(daysAgo: 0..<25)
        XCTAssertNil(RecapViewModel(store: bench.store, haptics: bench.haptics).offer)
    }

    func testYearComesFirstThenTheMonthThenSilence() {
        let (bench, recap) = newYear()
        XCTAssertEqual(recap.offer?.kind, .year)
        recap.finish()
        XCTAssertEqual(recap.offer?.kind, .month)
        XCTAssertEqual(recap.offer?.summary.dayCount, 25)
        recap.finish()
        XCTAssertNil(recap.offer)
        XCTAssertEqual(bench.storage.settings.seenRecaps, ["2026", "2026-12"])
        XCTAssertNil(newYear(bench.storage).recap.offer, "Yeniden açılışta geri gelmez")
    }
}
