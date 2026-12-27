import XCTest
@testable import OpaliaCore

final class JournalTests: XCTestCase {
    private let today = DayKey(year: 2026, month: 12, day: 27)

    private func record(_ day: DayKey, _ emotions: [(Emotion, Double)] = [(.joy, 1)]) -> DayRecord {
        let mix = emotions.map { ColorShare(potionID: $0.rawValue, name: $0.rawValue, color: $0.color, ratio: $1) }
        return DayRecord(day: day, look: OrbLook(seed: day.orbSeed, mix: mix))
    }

    func testDayKeyArithmetic() {
        XCTAssertEqual(today.description, "2026-12-27")
        XCTAssertEqual(today.weekday, 6)
        XCTAssertEqual((today + 5).description, "2027-01-01")
        XCTAssertEqual(DayKey(year: 1970, month: 1, day: 1).number, 0)
        XCTAssertEqual(DayKey(year: 2028, month: 2, day: 29).description, "2028-02-29")
        XCTAssertNil(DayKey(string: "2026-02-30"))
        XCTAssertEqual(DayKey(string: "2026-02-28").map { $0 + 1 }?.description, "2026-03-01")
        XCTAssertEqual(DayKey(date: today.date), today)
    }

    func testMonthGrid() {
        let december = MonthKey(year: 2026, month: 12)
        XCTAssertEqual(december + 1, MonthKey(year: 2027, month: 1))
        XCTAssertEqual(december + -12, MonthKey(year: 2025, month: 12))
        XCTAssertEqual(december.count, 31)
        XCTAssertEqual(december.gridDays.count, 35)
        XCTAssertEqual(december.gridDays.first?.description, "2026-11-30")
    }

    func testStreakForgivesOneDayPerWeek() {
        // 27 Aralık pazar. 23'ü boş, aynı haftada tek boş gün affedilir.
        var journal = Journal(records: (0..<14).filter { $0 != 4 }.map { record(today - $0) })
        XCTAssertEqual(journal.streak(today: today), 13)
        XCTAssertFalse(journal.hasRestDay(today: today))
        journal.delete(today)
        XCTAssertEqual(journal.streak(today: today), 12)
        journal.delete(today - 2)
        XCTAssertEqual(journal.streak(today: today), 2)
        XCTAssertEqual(Journal().streak(today: today), 0)
    }

    func testSummaryWeighsDaysEqually() throws {
        let days = [record(today, [(.joy, 1)]), record(today - 1, [(.joy, 0.5), (.peace, 0.5)])]
        let summary = try XCTUnwrap(Journal.summary(of: days, seed: 1))
        XCTAssertEqual(summary.shares.map(\.potionID), ["joy", "peace"])
        XCTAssertEqual(summary.shares[0].ratio, 0.75, accuracy: 1e-9)
        XCTAssertEqual(summary.rest, 0, accuracy: 1e-9)
        XCTAssertNil(Journal.summary(of: [], seed: 1))
    }

    func testSummaryShowsFourColorsAndRest() throws {
        let mix = Emotion.allCases.prefix(6).map { ($0, 1.0 / 6) }
        let summary = try XCTUnwrap(Journal.summary(of: [record(today, mix)], seed: 1))
        XCTAssertEqual(summary.look.mix.count, 4)
        XCTAssertEqual(summary.look.mix.reduce(0) { $0 + $1.ratio }, 1, accuracy: 1e-9)
        XCTAssertEqual(summary.rest, 1.0 / 3, accuracy: 1e-9)
    }

    func testThemeSkipsEditedPotions() {
        var shelf = PotionShelf()
        shelf.edit("joy", name: "Kahkaha", color: HexColor(0x123456))
        shelf.apply(.pastel)
        XCTAssertEqual(shelf["joy"]?.color, HexColor(0x123456))
        XCTAssertNotEqual(shelf["peace"]?.color, Emotion.peace.color)
        shelf.restoreDefaults()
        XCTAssertNil(shelf["joy"]?.customName)
    }

    func testShelfCapacity() throws {
        var shelf = PotionShelf()
        shelf.add(name: "Bir", color: HexColor(0x808080))
        shelf.add(name: "İki", color: HexColor(0x44AAFF))
        let third = shelf.add(name: "Üç", color: HexColor(0x44FFAA))
        XCTAssertEqual(shelf.visible.count, PotionShelf.capacity)
        XCTAssertTrue(third.isHidden)
        XCTAssertThrowsError(try shelf.setHidden(false, for: third.id))
        try shelf.setHidden(true, for: "joy")
        try shelf.setHidden(false, for: third.id)
        XCTAssertTrue(shelf.visible.contains { $0.id == third.id })
    }

    func testCustomColorsStayReadable() {
        XCTAssertGreaterThanOrEqual(OKLCH(HexColor(0x101010).legible).lightness, 0.55)
        XCTAssertEqual(Emotion.joy.color.legible, Emotion.joy.color)
        XCTAssertEqual(HexColor(string: "#0A0B0C")?.description, "#0A0B0C")
    }

    func testPartnerNeverSeesNamesNotesOrPhotos() throws {
        var mine = record(today, [(.joy, 0.6), (.peace, 0.4)])
        mine.look.mix[0].name = "Tatlı Telaş"
        mine.note = "Gizli not"
        mine.hasPhoto = true
        let json = String(decoding: try JSONEncoder().encode(PartnerPayload(sharing: mine)), as: UTF8.self)
        for secret in ["Telaş", "Gizli", "hoto", "joy", "peace", "note", "name"] { XCTAssertFalse(json.contains(secret), secret) }
        XCTAssertEqual(PartnerPayload(sharing: mine).look.mix.map(\.color), mine.look.mix.map(\.color))
    }

    func testSampleJournalHasRunningStreak() {
        let journal = Journal(records: SampleJournal.records(today: today, names: \.rawValue, notes: ["Not"]))
        XCTAssertGreaterThan(journal.streak(today: today), 9)
        XCTAssertNil(journal[today])
    }

    func testRecapIsOfferedWhenAPeriodEnds() {
        func journal(_ days: ClosedRange<DayKey>) -> Journal {
            let mix = [ColorShare(potionID: "joy", name: "Neşe", color: HexColor(0xFFD03A), ratio: 1)]
            return Journal(records: (days.lowerBound.number...days.upperBound.number).map { DayRecord(day: DayKey(number: $0), look: OrbLook(seed: 1, mix: mix)) })
        }
        let new = DayKey(year: 2027, month: 1, day: 1), all = journal(DayKey(year: 2026, month: 10, day: 1)...(new - 1))
        XCTAssertEqual(all.recapDue(today: new, seen: []), .year(2026))
        XCTAssertEqual(all.recapDue(today: new, seen: ["2026"]), .month(MonthKey(year: 2026, month: 12)))
        XCTAssertNil(all.recapDue(today: new, seen: ["2026", "2026-12"]))
        XCTAssertEqual(all.recapDue(today: new - 1, seen: ["2026"]), .month(MonthKey(year: 2026, month: 12)), "Son gün dolunca hemen önerilir")
        XCTAssertNil(journal((new - 40)...(new - 2)).recapDue(today: new - 1, seen: []), "Son gün boşken beklenir")
        XCTAssertNil(all.recapDue(today: new + 7, seen: []), "İlk haftadan sonra önerilmez")
        XCTAssertNil(journal((new - 2)...(new - 1)).recapDue(today: new, seen: []), "İki küreyle özet çıkmaz")
        XCTAssertEqual(all.yearSummary(2026)?.dayCount, 92)
        XCTAssertNil(all.yearSummary(2025))
    }
}
