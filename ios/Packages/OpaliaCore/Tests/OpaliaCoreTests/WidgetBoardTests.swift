import Foundation
import XCTest
@testable import OpaliaCore

/// Widget'lara giden küreler ve uygulama açılmadan değişen günler.
final class WidgetBoardTests: XCTestCase {
    private typealias Board = WidgetBoard<OrbLook>

    /// 27 Aralık 2026, pazar
    private let today = Fixture.today

    private func board(daysAgo offsets: [Int], pairing: Board.Pairing = .unavailable) -> Board {
        Board(journal: Fixture.journal(daysAgo: offsets), day: today, pairing: pairing)
    }

    private func pair(mine: Bool, partner: DayKey?) -> Board.Pair {
        Board.Pair(mine: mine ? Fixture.record() : nil, partner: partner.map { PartnerPayload(sharing: Fixture.record($0, [(.sad, 1)])) }, day: today)
    }

    func testShowsTheSameOrbsAsTheApp() {
        let journal = Fixture.journal(daysAgo: [0, 2, 6, 7, 26, 27]), board = Board(journal: journal, day: today, pairing: .unavailable)
        XCTAssertEqual(board.today, journal[today]?.look)
        XCTAssertEqual(board.week?.orb, journal.weekSummary(containing: today)?.look)
        XCTAssertEqual(board.week?.dayCount, 3)
        XCTAssertEqual(board.weekDays.map { $0 != nil }, [true, false, false, false, true, false, true])
        XCTAssertEqual(board.monthDays.count, 31)
        XCTAssertEqual(board.monthDays.indices.filter { board.monthDays[$0] != nil }, [0, 19, 20, 24, 26], "30 Kasım sayılmaz")
        XCTAssertEqual(board.monthDays[26], board.today)
        XCTAssertTrue(board.empty.mix.isEmpty)
    }

    func testAnEmptyJournalHasNoOrbs() {
        let board = board(daysAgo: [])
        XCTAssertNil(board.today)
        XCTAssertNil(board.week)
        XCTAssertEqual(board.monthDays, Array(repeating: nil, count: 31))
        XCTAssertEqual(board.weekDays, Array(repeating: nil, count: 7))
    }

    // MARK: Gün dönümü

    func testMidnightEmptiesWhatEnded() {
        let board = board(daysAgo: [0, 1], pairing: .paired(pair(mine: true, partner: today)))
        XCTAssertEqual(board.on(today), board)

        // Pazartesi: gün ve hafta biter, ay sürer.
        let monday = board.on(today + 1)
        XCTAssertEqual(monday.day, today + 1)
        XCTAssertNil(monday.today)
        XCTAssertNil(monday.week)
        XCTAssertEqual(monday.weekDays, Array(repeating: nil, count: 7))
        XCTAssertEqual(monday.monthDays, board.monthDays)
        XCTAssertEqual(monday.pairing, .paired(pair(mine: false, partner: nil)), "Dünkü Ortak Küre bugünün değil")

        XCTAssertEqual(board.on(DayKey(year: 2027, month: 2, day: 1)).monthDays, Array(repeating: nil, count: 28), "Yeni ay kendi gün sayısıyla başlar")
    }

    func testTheWeekGoesOnAfterAMidweekMidnight() {
        let friday = today - 2, board = Board(journal: Fixture.journal(daysAgo: [2, 3]), day: friday, pairing: .unpaired).on(friday + 1)
        XCTAssertNil(board.today)
        XCTAssertEqual(board.week?.dayCount, 2)
        XCTAssertEqual(board.weekDays.compactMap { $0 }.count, 2)
        XCTAssertEqual(board.pairing, .unpaired)
    }

    // MARK: Eşleşme

    func testPartnerIsVeiledUntilMineIsPoured() {
        XCTAssertTrue(pair(mine: false, partner: today).isVeiled)
        XCTAssertFalse(pair(mine: true, partner: today).isVeiled)
        XCTAssertFalse(pair(mine: false, partner: nil).isVeiled)
        XCTAssertNil(pair(mine: false, partner: today).shared)
        XCTAssertNotNil(pair(mine: true, partner: today).shared)
    }

    func testYesterdaysPartnerOrbIsNotShown() {
        let pair = pair(mine: true, partner: today - 1)
        XCTAssertNil(pair.partner)
        XCTAssertNil(pair.shared)
    }

    // MARK: Aktarma

    func testMapKeepsEveryOrbInItsPlace() async {
        let board = board(daysAgo: [0, 6], pairing: .paired(pair(mine: true, partner: today)))
        var sizes: [Board.Size] = []
        let names = await board.map { look, size -> String in
            sizes.append(size)
            return "\(look.seed)"
        }
        XCTAssertEqual(sizes.filter { $0 == .small }.count, 4, "İki gün hem haftada hem ayda")
        XCTAssertEqual(names.today, board.today.map { "\($0.seed)" })
        XCTAssertEqual(names.week?.orb, board.week.map { "\($0.orb.seed)" })
        XCTAssertEqual(names.week?.dayCount, 2)
        XCTAssertEqual(names.weekDays.map { $0 != nil }, board.weekDays.map { $0 != nil })
        XCTAssertEqual(names.monthDays, board.monthDays.map { $0.map { "\($0.seed)" } })
        guard case let .paired(pair) = names.pairing else { return XCTFail("Eşleşme kayboldu") }
        XCTAssertTrue(pair.mine != nil && pair.partner != nil && pair.shared != nil)
        for state in [Board.Pairing.unavailable, .unpaired] {
            let mapped = await self.board(daysAgo: [], pairing: state).map { look, _ in look }
            XCTAssertEqual(mapped.pairing, state)
        }
    }

    /// Yeni bir alan eklenirse bu test durur: önce gizlilik kararı verilmelidir.
    func testFileCarriesOnlyTheseFields() async throws {
        let board = await board(daysAgo: [0], pairing: .paired(pair(mine: true, partner: today))).map { _, _ in Data([1]) }
        let object = try JSONSerialization.jsonObject(with: JSONEncoder().encode(board)) as? [String: Any]
        XCTAssertEqual(Set(try XCTUnwrap(object).keys), ["day", "empty", "today", "week", "weekDays", "monthDays", "pairing"])
        XCTAssertEqual(Set(try XCTUnwrap(object?["week"] as? [String: Any]).keys), ["orb", "dayCount"])
        let encoded = try PropertyListEncoder().encode(board)
        XCTAssertEqual(try PropertyListDecoder().decode(WidgetBoard<Data>.self, from: encoded), board)
    }
}
