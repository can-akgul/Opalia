import XCTest
@testable import OpaliaCore

/// Dökme, karıştırma ve geri almanın kuralları.
final class PourSessionTests: XCTestCase {
    private var session: PourSession!

    override func setUp() { session = PourSession(day: Fixture.today) }

    private func run(_ seconds: Double) { for step in 0..<Int(seconds * 60) { session.advance(by: 1 / 60, clock: Double(step) / 60) } }

    private func pour(_ emotion: Emotion, _ seconds: Double = 0.5) {
        session.begin(potionID: emotion.rawValue, name: emotion.rawValue, color: emotion.color)
        run(seconds)
        session.end()
    }

    func testEmptySession() {
        XCTAssertTrue(session.isEmpty)
        XCTAssertFalse(session.canUndo)
        XCTAssertFalse(session.undo())
        run(0.2)
        XCTAssertEqual(session.level, 0)
        XCTAssertEqual(session.ratios, [])
    }

    func testPouringTheSameColorGrowsItsShare() {
        pour(.joy)
        pour(.peace)
        let before = session.ratios[0]
        pour(.joy, 1)
        XCTAssertEqual(session.portions.map(\.potionID), ["joy", "peace"], "Aynı iksir ikinci bir renk açmaz")
        XCTAssertGreaterThan(session.ratios[0], before)
        XCTAssertEqual(session.ratios.reduce(0, +), 1, accuracy: 1e-9)
    }

    func testLevelRisesAndFills() {
        pour(.joy, 0.4)
        let low = session.level
        XCTAssertGreaterThan(low, 0)
        XCTAssertLessThan(low, 1)
        pour(.joy, 3)
        run(1)
        XCTAssertEqual(session.level, 1)
        XCTAssertEqual(session.surface, 1)
    }

    func testUndoWalksBackPourByPour() {
        pour(.joy)
        let first = session.mix
        pour(.peace)
        XCTAssertTrue(session.undo())
        XCTAssertEqual(session.mix, first)
        XCTAssertTrue(session.undo())
        XCTAssertTrue(session.isEmpty)
        run(3)
        XCTAssertEqual(session.level, 0, "Geri alınan küre boşalmalı")
    }

    func testUndoIsBlockedWhilePouring() {
        session.begin(potionID: "joy", name: "", color: Emotion.joy.color)
        XCTAssertFalse(session.undo())
        session.end()
        XCTAssertTrue(session.undo())
    }

    func testStirringCanBeUndoneAndNeverChangesAmounts() {
        pour(.joy)
        pour(.peace)
        run(1)
        let mix = session.mix, pattern = session.look(texture: .glass).warp
        session.beginStir()
        for step in 0..<20 { session.stir(at: SIMD2(Float(step) * 0.04 - 0.4, 0), by: SIMD2(0.04, 0.02)) }
        XCTAssertTrue(session.isStirring)
        session.endStir()
        run(0.5)
        XCTAssertFalse(session.isStirring)
        XCTAssertEqual(session.mix, mix)
        XCTAssertNotEqual(session.look(texture: .glass).warp, pattern)
        session.undo()
        XCTAssertEqual(session.look(texture: .glass).warp, pattern)
    }

    /// `frames` kare boyunca desenin değişip değişmediği.
    private func flows(_ frames: Int) -> Bool {
        let before = session.field.warp
        run(Double(frames) / 60)
        return session.field.warp != before
    }

    private func swipe() {
        session.beginStir()
        for step in 0..<20 {
            session.stir(at: SIMD2(Float(step) * 0.03 - 0.3, 0), by: SIMD2(0.03, 0))
            run(1 / 60)
        }
    }

    func testLiquidKeepsFlowingAfterTheFingerLiftsThenSettles() {
        pour(.joy)
        pour(.peace)
        run(1)
        swipe()
        session.endStir()
        XCTAssertTrue(session.isFlowing)
        XCTAssertTrue(flows(6), "Hareket birden kesilmemeli")
        run(1.2)
        XCTAssertFalse(session.isFlowing)
        XCTAssertFalse(flows(30))
    }

    func testLiquidSettlesUnderAStillFinger() {
        pour(.joy)
        pour(.peace)
        run(1)
        swipe()
        XCTAssertTrue(flows(12), "Duran parmağın altında akış yumuşakça söner")
        run(2)
        session.endStir()
        run(0.1)
        XCTAssertFalse(session.isFlowing, "Duran parmak kalkınca sıvı yeniden fırlamaz")
    }

    func testSavedPatternDoesNotDriftAway() {
        pour(.joy)
        pour(.peace)
        run(1)
        swipe()
        session.endStir()
        let saved = session.look(texture: .glass)
        session.seal()
        run(1)
        XCTAssertEqual(session.look(texture: .glass).warp, saved.warp)
    }

    func testSealingClosesHistory() {
        pour(.joy, 0.3)
        session.seal()
        XCTAssertFalse(session.canUndo)
        run(2)
        XCTAssertEqual(session.level, 1, "Kaydedilen küre dolu görünür")
    }

    func testReopenedOrbKeepsItsLook() {
        pour(.love)
        pour(.focus)
        run(1)
        let look = session.look(texture: .gold)
        session = PourSession(day: Fixture.today, look: look)
        let reopened = session.look(texture: .gold)
        XCTAssertEqual(reopened.warp, look.warp)
        XCTAssertEqual(reopened.seed, look.seed)
        for (a, b) in zip(reopened.mix, look.mix) { XCTAssertEqual(a.ratio, b.ratio, accuracy: 1e-9) }
        XCTAssertEqual(session.level, 1)
    }

    func testStirringAReopenedOrbChangesTheStoredPattern() {
        pour(.love)
        pour(.focus)
        let look = session.look(texture: .glass)
        session = PourSession(day: Fixture.today, look: look)
        session.beginStir()
        session.stir(at: SIMD2(0, 0), by: SIMD2(0.3, 0.1))
        session.endStir()
        XCTAssertNotEqual(session.look(texture: .glass).warp, look.warp)
        session.undo()
        XCTAssertEqual(session.look(texture: .glass).warp, look.warp)
    }

    func testLastColorCannotBeRemoved() {
        pour(.joy)
        session.remove(at: 0)
        session.remove(at: 9)
        XCTAssertEqual(session.portions.count, 1)
    }

    func testDaysHaveDifferentPatterns() {
        XCTAssertEqual(Set((0..<365).map { (Fixture.today + $0).orbSeed }).count, 365)
    }
}
