import XCTest
@testable import OpaliaCore

/// Seri kuralları: tek boş gün seriyi bitirir, bugün boşken seri kırılmaz.
final class StreakTests: XCTestCase {
    private let today = Fixture.today

    func testEmptyTodayDoesNotBreakTheStreak() {
        XCTAssertEqual(Fixture.journal(daysAgo: 1...5).streak(today: today), 5)
        XCTAssertEqual(Fixture.journal(daysAgo: 0...5).streak(today: today), 6)
    }

    func testOneMissedDayEndsIt() {
        XCTAssertEqual(Fixture.journal(daysAgo: [0, 2, 3, 4]).streak(today: today), 1)
        XCTAssertEqual(Fixture.journal(daysAgo: [2, 3, 4]).streak(today: today), 0, "Dün unutulduysa seri bitmiştir")
    }

    func testDeletingADayCutsIt() {
        var journal = Fixture.journal(daysAgo: 0..<10)
        journal.delete(today - 4)
        XCTAssertEqual(journal.streak(today: today), 4)
        XCTAssertEqual(journal.bestStreak(today: today), 5)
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
}
