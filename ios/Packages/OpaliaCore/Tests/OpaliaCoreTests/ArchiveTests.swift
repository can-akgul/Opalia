import XCTest
@testable import OpaliaCore

/// Günlüğün sorguları ve telefona yazılan kayıt biçimi.
final class ArchiveTests: XCTestCase {
    private let today = Fixture.today

    func testRecordsComeInDayOrder() {
        let journal = Fixture.journal(daysAgo: [3, 0, 9, 1])
        XCTAssertEqual(journal.all.map(\.day), [today - 9, today - 3, today - 1, today])
        XCTAssertEqual(journal.records(in: (today - 3)...(today - 1)).map(\.day), [today - 3, today - 1])
        XCTAssertEqual(journal.firstDay, today - 9)
        XCTAssertEqual(journal.count, 4)
    }

    func testSavingADayReplacesIt() {
        var journal = Fixture.journal(daysAgo: [0])
        journal.save(Fixture.record(today, [(.sad, 1)]))
        XCTAssertEqual(journal.count, 1)
        XCTAssertEqual(journal[today]?.look.mix.first?.potionID, "sad")
        journal.delete(today)
        XCTAssertTrue(journal.isEmpty)
    }

    func testYearIncludesBothEnds() {
        let journal = Journal(records: ["2025-12-31", "2026-01-01", "2026-12-31", "2027-01-01"].map { Fixture.record(DayKey(string: $0)!) })
        XCTAssertEqual(journal.records(year: 2026).map(\.day.description), ["2026-01-01", "2026-12-31"])
    }

    func testPeriodOrbsAreStableAndDifferent() throws {
        let journal = Fixture.journal(daysAgo: 0..<20)
        let week = try XCTUnwrap(journal.weekSummary(containing: today)), month = try XCTUnwrap(journal.monthSummary(today.monthKey))
        XCTAssertEqual(week.dayCount, 7)
        XCTAssertEqual(month.dayCount, 20)
        XCTAssertEqual(journal.monthSummary(today.monthKey), month)
        XCTAssertNotEqual(week.look.seed, month.look.seed)
        XCTAssertNil(journal.monthSummary(MonthKey(year: 2020, month: 1)))
    }

    func testRenamedPotionUsesItsLatestNameInSummaries() throws {
        var old = Fixture.record(today - 1), new = Fixture.record(today)
        old.look.mix[0].name = "Neşe"
        new.look.mix[0].name = "Kahkaha"
        XCTAssertEqual(try XCTUnwrap(Journal.summary(of: [old, new], seed: 1)).shares.map(\.name), ["Kahkaha"])
    }

    func testRecordRoundTrip() throws {
        for music in [DayMusic.ambience(.ocean), .link("https://example.com/a?b=c"), nil] {
            var record = Fixture.record(today, [(.joy, 0.6), (.peace, 0.4)])
            record.note = "Çok güzel bir gün 🌊\n\"tırnak\""
            record.music = music
            record.hasPhoto = true
            record.look.warp = Data([1, 2, 3])
            record.look.texture = .frost
            XCTAssertEqual(try JSONDecoder().decode(DayRecord.self, from: JSONEncoder().encode(record)), record)
        }
    }

    /// Eski sürümün yazdığı dosya her zaman açılabilmeli. Bu metin değiştirilirse kullanıcıların arşivi kaybolur.
    func testStoredFormatStillOpens() throws {
        let stored = ##"{"day":"2026-12-27","hasPhoto":false,"look":{"mix":[{"color":"#FFD03A","name":"Neşe","potionID":"joy","ratio":1}],"seed":42,"texture":1},"music":{"ambience":{"_0":"rain"}},"note":"Not"}"##
        let record = try JSONDecoder().decode(DayRecord.self, from: Data(stored.utf8))
        XCTAssertEqual(record.day, today)
        XCTAssertEqual(record.look.mix.first?.color, Emotion.joy.color)
        XCTAssertEqual(record.look.texture, .frost)
        XCTAssertEqual(record.music, .ambience(.rain))
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        XCTAssertEqual(String(decoding: try encoder.encode(record), as: UTF8.self), stored)
    }

    func testDetails() {
        var record = Fixture.record()
        XCTAssertFalse(record.hasDetails)
        record.note = "x"
        XCTAssertTrue(record.hasDetails)
    }

    func testPercentsRoundFairly() {
        XCTAssertEqual(Percent.round([1.0 / 3, 1.0 / 3, 1.0 / 3]).reduce(0, +), 100)
        XCTAssertEqual(Percent.round([0.335, 0.335, 0.33]), [34, 33, 33])
        XCTAssertEqual(Percent.round([0.2, 0.3]).reduce(0, +), 50, "Eksik kürede toplam 100'e tamamlanmaz")
        XCTAssertEqual(Percent.round([]), [])
    }
}
