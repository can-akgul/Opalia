import XCTest
@testable import OpaliaCore

final class CalendarTests: XCTestCase {
    /// Hazır takvimle uzun bir aralıkta karşılaştırma: artık yıllar ve yüzyıl sonları dahil.
    func testEveryDayMatchesFoundation() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        for number in stride(from: DayKey(year: 1899, month: 12, day: 1).number, to: DayKey(year: 2101, month: 2, day: 1).number, by: 17) {
            let day = DayKey(number: number), date = Date(timeIntervalSince1970: Double(number) * 86_400)
            let c = calendar.dateComponents([.year, .month, .day, .weekday], from: date)
            XCTAssertEqual([day.year, day.month, day.day], [c.year, c.month, c.day])
            XCTAssertEqual(day.weekday, (c.weekday! + 5) % 7)
            XCTAssertEqual(DayKey(year: day.year, month: day.month, day: day.day), day)
        }
    }

    func testDayFollowsThePhonesTimeZone() {
        // 2026-12-31 22:30 UTC: İstanbul'da yılbaşı, New York'ta hâlâ akşamüstü.
        let moment = Date(timeIntervalSince1970: 1_798_756_200)
        func day(_ zone: String) -> String {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = TimeZone(identifier: zone)!
            return DayKey(date: moment, calendar: calendar).description
        }
        XCTAssertEqual(day("Europe/Istanbul"), "2027-01-01")
        XCTAssertEqual(day("America/New_York"), "2026-12-31")
    }

    /// Hicri ya da Budist takvim kullanan telefonda da kayıt miladi güne yazılır.
    func testNonGregorianPhonesKeepGregorianDays() {
        var buddhist = Calendar(identifier: .buddhist)
        buddhist.timeZone = TimeZone(identifier: "UTC")!
        XCTAssertEqual(DayKey(date: Date(timeIntervalSince1970: 0), calendar: buddhist).description, "1970-01-01")
    }

    func testTextFormIsStrict() {
        for bad in ["2026-1-5", "2026-13-01", "2026-02-29", "27-12-2026", "2026-12", "", "2026-12-27T00"] { XCTAssertNil(DayKey(string: bad), bad) }
        XCTAssertThrowsError(try JSONDecoder().decode([DayKey].self, from: Data(#"["2026-02-30"]"#.utf8)))
    }

    func testWeekStartsOnMonday() {
        let week = Fixture.today.week
        XCTAssertEqual(week.lowerBound.description, "2026-12-21")
        XCTAssertEqual(week.upperBound, Fixture.today)
        XCTAssertEqual((Fixture.today + 1).monday, Fixture.today + 1)
    }

    func testMonthBounds() {
        XCTAssertEqual(MonthKey(year: 2028, month: 2).count, 29)
        XCTAssertEqual(MonthKey(year: 2026, month: 2).count, 28)
        XCTAssertEqual(MonthKey(year: 2026, month: 12).last.description, "2026-12-31")
        XCTAssertEqual(MonthKey(year: 2026, month: 14), MonthKey(year: 2027, month: 2))
        XCTAssertEqual(MonthKey(year: 2026, month: 0), MonthKey(year: 2025, month: 12))
        XCTAssertLessThan(MonthKey(year: 2026, month: 12), MonthKey(year: 2027, month: 1))
    }

    func testGridAlwaysHoldsWholeWeeks() {
        for offset in 0..<48 {
            let month = MonthKey(year: 2025, month: 1) + offset, grid = month.gridDays
            XCTAssertEqual(grid.count % 7, 0)
            XCTAssertEqual(grid.first?.weekday, 0)
            XCTAssertTrue(grid.contains(month.first) && grid.contains(month.last))
        }
    }
}
