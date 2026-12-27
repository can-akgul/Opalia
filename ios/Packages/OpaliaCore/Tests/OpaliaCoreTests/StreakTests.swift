import XCTest
@testable import OpaliaCore

/// Seri kuralları: haftada bir boş gün affedilir, bugün boşken seri kırılmaz.
final class StreakTests: XCTestCase {
    private let today = Fixture.today

    func testEmptyTodayDoesNotBreakTheStreak() {
        XCTAssertEqual(Fixture.journal(daysAgo: 1...5).streak(today: today), 5)
        XCTAssertEqual(Fixture.journal(daysAgo: 0...5).streak(today: today), 6)
    }

    func testTwoGapsInOneWeekBreakIt() {
        // Bugün pazar: 1 ve 3 gün öncesi aynı haftada.
        XCTAssertEqual(Fixture.journal(daysAgo: [0, 2, 4, 5]).streak(today: today), 2)
    }

    func testOneGapInEachWeekIsForgiven() {
        // 3 gün önce perşembe, 10 gün önce önceki perşembe.
        XCTAssertEqual(Fixture.journal(daysAgo: (0..<14).filter { $0 != 3 && $0 != 10 }).streak(today: today), 12)
    }

    func testStreakStopsAtTheFirstRecord() {
        XCTAssertEqual(Fixture.journal(daysAgo: [0]).streak(today: today), 1)
        XCTAssertEqual(Fixture.journal(daysAgo: [40]).streak(today: today), 0)
    }

    func testBestStreakRemembersThePast() {
        let journal = Fixture.journal(daysAgo: Array(100...120) + [0, 1])
        XCTAssertEqual(journal.streak(today: today), 2)
        XCTAssertEqual(journal.bestStreak(today: today), 21)
        XCTAssertEqual(Journal().bestStreak(today: today), 0)
        XCTAssertEqual(Fixture.journal(daysAgo: [-3]).bestStreak(today: today), 0, "Gelecekteki kayıt sayılmaz")
    }

    func testBestStreakIsNeverBelowTheCurrentOne() {
        var random = SeededRandom(seed: 11)
        for _ in 0..<60 {
            let journal = Fixture.journal(daysAgo: (0..<70).filter { _ in random.unit() < 0.8 })
            XCTAssertGreaterThanOrEqual(journal.bestStreak(today: today), journal.streak(today: today))
        }
    }

    /// En iyi seri, geçmişteki her günün o günkü serisinin en büyüğüdür.
    func testBestStreakEqualsTheHighestDailyStreak() {
        var random = SeededRandom(seed: 23)
        for _ in 0..<40 {
            let journal = Fixture.journal(daysAgo: (0..<50).filter { _ in random.unit() < 0.75 })
            let highest = (0..<50).map { journal.streak(today: today - $0) }.max()!
            XCTAssertEqual(journal.bestStreak(today: today), highest)
        }
    }

    func testRestDay() {
        XCTAssertTrue(Journal().hasRestDay(today: today))
        XCTAssertTrue(Fixture.journal(daysAgo: 1...6).hasRestDay(today: today))
        XCTAssertFalse(Fixture.journal(daysAgo: [1, 2, 3, 5, 6]).hasRestDay(today: today))
        XCTAssertTrue(Fixture.journal(daysAgo: [1, 2]).hasRestDay(today: today), "İlk kayıttan önceki günler boş sayılmaz")
    }
}
