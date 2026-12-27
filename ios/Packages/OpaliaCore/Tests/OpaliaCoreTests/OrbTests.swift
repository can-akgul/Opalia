import XCTest
@testable import OpaliaCore

final class OrbTests: XCTestCase {
    private func areas(_ field: ColorField, count: Int) -> [Double] {
        var hits = [Double](repeating: 0, count: count), total = 0.0
        for j in 0..<120 {
            for i in 0..<120 {
                let p = SIMD2((Float(i) + 0.5) / 60 - 1, (Float(j) + 0.5) / 60 - 1)
                if (p * p).sum() > 0.99 { continue }
                hits[field.dominantColor(at: p, count: count)] += 1
                total += 1
            }
        }
        return hits.map { $0 / total }
    }

    func testVisibleAreaMatchesRatios() {
        for ratios in [[0.45, 0.35, 0.20], [0.7, 0.3], [0.3, 0.25, 0.2, 0.1, 0.1, 0.05]] {
            let field = ColorField(seed: 4242)
            field.solve(ratios, iterations: 45, fromScratch: true)
            for (seen, wanted) in zip(areas(field, count: ratios.count), ratios) {
                XCTAssertEqual(seen, wanted, accuracy: 0.03)
            }
        }
    }

    func testStirringKeepsRatios() {
        let field = ColorField(seed: 9)
        for step in 0..<30 {
            let a = Float(step) * 0.3
            field.push(at: SIMD2(cos(a), sin(a)) * 0.5, by: SIMD2(-sin(a), cos(a)) * 0.1)
        }
        field.solve([0.6, 0.4], iterations: 45, fromScratch: true)
        XCTAssertEqual(areas(field, count: 2)[0], 0.6, accuracy: 0.03)
    }

    func testSameLookGivesSamePattern() throws {
        let session = PourSession(day: DayKey(year: 2026, month: 12, day: 27))
        pour(session, "joy", 0xFFD03A, seconds: 1)
        pour(session, "peace", 0x10B87A, seconds: 1)
        session.beginStir()
        for _ in 0..<20 { session.stir(at: SIMD2(0.2, 0.1), by: SIMD2(0.03, 0.02)) }
        session.endStir()
        let look = session.look(texture: .glass)
        let copy = try JSONDecoder().decode(OrbLook.self, from: JSONEncoder().encode(look))
        let a = look.makeField(), b = copy.makeField()
        XCTAssertEqual(a.warp, b.warp)
        XCTAssertEqual(a.offsets, b.offsets)
        XCTAssertEqual(look.warp?.count, 1152)
    }

    private func pour(_ session: PourSession, _ id: String, _ color: UInt32, seconds: Double) {
        session.begin(potionID: id, name: id, color: HexColor(color))
        for step in 0..<Int(seconds * 60) { session.advance(by: 1 / 60, clock: Double(step) / 60) }
        session.end()
        for step in 0..<90 { session.advance(by: 1 / 60, clock: Double(step) / 60) }
    }

    func testLongerHoldPoursFaster() {
        let session = PourSession(day: DayKey(number: 20_000))
        pour(session, "a", 1, seconds: 0.5)
        pour(session, "b", 2, seconds: 2)
        XCTAssertGreaterThan(session.ratios[1], 0.8)
        XCTAssertEqual(session.percents.reduce(0, +), 100)
    }

    func testSixColorLimitUndoAndRemove() {
        let session = PourSession(day: DayKey(number: 20_000))
        for i in 0..<6 { pour(session, "p\(i)", UInt32(i), seconds: 0.2) }
        XCTAssertFalse(session.canPour(potionID: "p6", color: HexColor(6)))
        XCTAssertTrue(session.canPour(potionID: "p2", color: HexColor(2)))
        session.remove(at: 0)
        XCTAssertEqual(session.portions.count, 5)
        XCTAssertEqual(session.percents.reduce(0, +), 100)
        XCTAssertTrue(session.undo())
        XCTAssertEqual(session.portions.map(\.potionID), (0..<6).map { "p\($0)" })
        for _ in 0..<6 { session.undo() }
        XCTAssertTrue(session.isEmpty)
        XCTAssertFalse(session.undo())
    }

    func testPercentsAlwaysTotalOneHundred() {
        XCTAssertEqual(Percent.round([1.0 / 3, 1.0 / 3, 1.0 / 3]).reduce(0, +), 100)
        XCTAssertEqual(Percent.round([0.125, 0.125, 0.75]).reduce(0, +), 100)
        XCTAssertEqual(Percent.round([0.3, 0.2]).reduce(0, +), 50)
    }

    func testSkyIsDeterministic() {
        XCTAssertEqual(NightSky.milkyWay(width: 40, height: 80), NightSky.milkyWay(width: 40, height: 80))
        XCTAssertGreaterThan(NightSky.stars(width: 390, height: 844).count, 500)
    }

    func testDomeKeepsOrbsInside() {
        let dome = DomePhysics(count: 200)
        dome.shake()
        for _ in 0..<120 { dome.advance() }
        XCTAssertTrue(dome.positions.allSatisfy { ($0 * $0).sum().squareRoot() < 1 - dome.radius + 0.02 })
        XCTAssertEqual(DomePhysics(count: 0).count, 0)
        XCTAssertEqual(DomePhysics(count: 1).advance(), 0)
    }

    func testDomeFillsOrbByOrb() {
        let dome = DomePhysics(count: 300, startsEmpty: true)
        XCTAssertEqual(dome.released, 0)
        for frame in 0..<420 {
            dome.release(upTo: frame)
            dome.advance()
        }
        for _ in 0..<150 { dome.advance() }
        XCTAssertEqual(dome.released, 300)
        XCTAssertTrue(dome.positions.allSatisfy { ($0 * $0).sum().squareRoot() < 1.0 })
        XCTAssertLessThan(dome.positions.map(\.y).reduce(0, +) / 300, -0.1, "Küreler dibe birikmeli")
    }

    func testShareLayoutsNeverOverlapOrLeaveTheirArea() {
        for count in [1, 2, 7, 28, 31, 200, 366] {
            for (layout, reach) in [(ShareLayout.galaxy(count: count, reach: 0.42), 0.46), (.orbits(count: count, inner: 0.335, outer: 0.465, largest: 0.045), 0.466)] {
                XCTAssertEqual(layout.centers.count, count)
                for (i, a) in layout.centers.enumerated() {
                    XCTAssertLessThan((a * a).sum().squareRoot() + layout.radius, reach)
                    for b in layout.centers.dropFirst(i + 1) {
                        XCTAssertGreaterThan(((a - b) * (a - b)).sum().squareRoot(), layout.radius * 1.98, "\(count)")
                    }
                }
            }
        }
    }

    func testAmbienceLoopsStayInRange() {
        for ambience in Ambience.allCases {
            let loop = AmbienceSynth.loop(ambience, sampleRate: 8000, seconds: 3)
            XCTAssertEqual(loop.count, 24_000)
            XCTAssertLessThan(loop.map(abs).max()!, 1)
            XCTAssertGreaterThan(loop.map(abs).max()!, 0.02)
        }
    }
}
