import OpaliaCore
import UIKit
import XCTest
@testable import Opalia

@MainActor
final class CalendarViewModelTests: XCTestCase {
    private let december = MonthKey(year: 2026, month: 12)

    private func page() -> CGImage? { UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8)).image { $0.fill(CGRect(x: 0, y: 0, width: 8, height: 8)) }.cgImage }

    func testPagesStopAtTheFirstOrbAndToday() {
        let calendar = Bench(daysAgo: [0, 40]).makeCalendar()
        XCTAssertEqual(calendar.month, december)
        XCTAssertFalse(calendar.canTurn(1))
        XCTAssertTrue(calendar.canTurn(-1))
        calendar.turn(-1) { _ in nil }
        XCTAssertEqual(calendar.month, december + -1, "Yaprak çizilemezse ay doğrudan değişir")
        XCTAssertFalse(calendar.canTurn(-1))
        XCTAssertFalse(Bench().makeCalendar().canTurn(-1))
    }

    func testTurningAPage() async throws {
        let bench = Bench(daysAgo: [0, 40]), calendar = bench.makeCalendar()
        var drawn: [MonthKey] = []
        calendar.curl.pageFrame = CGRect(x: 0, y: 0, width: 300, height: 300)
        func turn(completed: Bool) async throws {
            XCTAssertTrue(calendar.beginTurn(-1) { drawn.append($0); return self.page() })
            XCTAssertTrue(calendar.isFlipping)
            XCTAssertFalse(calendar.beginTurn(-1) { _ in self.page() }, "Dönen yaprak bitmeden ikincisi başlamaz")
            calendar.endTurn(completed: completed, duration: 0.01)
            try await Task.sleep(for: .milliseconds(30))
            bench.run(1 / 60, calendar.curl.render)
            XCTAssertFalse(calendar.isFlipping)
        }
        try await turn(completed: false)
        XCTAssertEqual(calendar.month, december, "Yarıda bırakılan yaprak geri döner")
        try await turn(completed: true)
        XCTAssertEqual(calendar.month, december + -1)
        XCTAssertEqual(drawn, [december + -1, december + -1])
    }

    func testSummariesFollowTheVisibleMonth() {
        let november = Bench.record(DayKey(year: 2026, month: 11, day: 30), [(.sad, 1)])
        let calendar = Bench([Bench.record(), Bench.record(Bench.today - 1, [(.love, 1)]), november]).makeCalendar()
        XCTAssertEqual(calendar.weekSummary?.summary.dayCount, 2)
        XCTAssertEqual(calendar.monthSummary?.looks.count, 2)
        calendar.turn(-1) { _ in nil }
        XCTAssertEqual(calendar.monthSummary?.summary.shares.map(\.potionID), ["sad"])
        XCTAssertEqual(calendar.weekSummary?.summary.dayCount, 1)
        XCTAssertNil(Bench().makeCalendar().monthSummary)
    }
}

@MainActor
final class DomeViewModelTests: XCTestCase {
    /// Verilen küreye dokunulabilen bir nokta arar.
    private func point(of day: DayKey, in dome: DomeViewModel) -> CGPoint? {
        for y in stride(from: 0, to: 844, by: 6) {
            for x in stride(from: 0, to: 390, by: 6) where dome.scene.pick(at: CGPoint(x: x, y: y))?.day == day { return CGPoint(x: x, y: y) }
        }
        return nil
    }

    func testScopeDecidesWhichOrbsAreInside() async {
        let bench = Bench(daysAgo: [0, 1, 40, 400]), dome = bench.makeDome()
        await dome.load()
        XCTAssertEqual(dome.records.count, 3)
        dome.scope = .month
        await dome.load()
        XCTAssertEqual(dome.records.count, 2)
        dome.scope = .all
        await dome.load()
        XCTAssertEqual(dome.records.map(\.day), [400, 40, 1, 0].map { Bench.today - $0 })
        XCTAssertEqual(bench.storage.settings.domeScope, .all)
        XCTAssertFalse(dome.isLoading)
    }

    func testPeriodStaysInsideTheArchive() {
        let dome = Bench(daysAgo: [0, 40, 400]).makeDome()
        XCTAssertFalse(dome.canStep(1))
        XCTAssertTrue(dome.canStep(-1))
        dome.step(-1)
        XCTAssertEqual(dome.month.year, 2025)
        XCTAssertFalse(dome.canStep(-1))
        dome.step(1)
        XCTAssertEqual(dome.month, Bench.today.monthKey)
    }

    func testFirstTouchApproachesSecondOpensTheDay() async throws {
        let bench = Bench(daysAgo: 0..<5), dome = bench.makeDome(), day = Bench.today - 2
        await dome.load()
        bench.run(1, dome.scene.render)
        let far = try XCTUnwrap(point(of: day, in: dome))
        XCTAssertNil(dome.select(at: far))
        XCTAssertEqual(dome.selected?.day, day)
        bench.run(2, dome.scene.render)
        XCTAssertTrue(dome.isClose)
        let near = try XCTUnwrap(point(of: day, in: dome))
        XCTAssertEqual(dome.select(at: near), day)
        XCTAssertNil(dome.select(at: CGPoint(x: -500, y: -500)), "Boşluğa dokununca bütüne dönülür")
        XCTAssertNil(dome.selected)
    }

    func testWalkingBetweenDays() async throws {
        let bench = Bench(daysAgo: [0, 3, 9]), dome = bench.makeDome()
        await dome.load()
        XCTAssertFalse(dome.canWalk(1), "Seçili küre yokken yürünmez")
        bench.run(1, dome.scene.render)
        _ = dome.select(at: try XCTUnwrap(point(of: Bench.today - 3, in: dome)))
        dome.walk(1)
        XCTAssertEqual(dome.selected?.day, Bench.today)
        XCTAssertFalse(dome.canWalk(1))
        dome.walk(-1)
        dome.walk(-1)
        XCTAssertEqual(dome.selected?.day, Bench.today - 9)
        XCTAssertFalse(dome.canWalk(-1))
    }

    func testNewOrbFallsInOnce() async {
        let bench = Bench(daysAgo: 0..<4), dome = bench.makeDome()
        bench.store.arrival = Bench.today
        await dome.load()
        XCTAssertNil(bench.store.arrival)
        bench.run(6, dome.scene.render)
        XCTAssertEqual(bench.haptics.ticks, 1)
        XCTAssertTrue(bench.sound.effects.contains(.tick))
        XCTAssertEqual(dome.selected?.day, Bench.today, "Oturunca kamera yanına gider")
    }

    func testEmptyDome() async {
        let bench = Bench(), dome = bench.makeDome()
        await dome.load()
        bench.run(0.1, dome.scene.render)
        XCTAssertNil(dome.select(at: CGPoint(x: 195, y: 300)))
        XCTAssertEqual(dome.records, [])
    }
}
