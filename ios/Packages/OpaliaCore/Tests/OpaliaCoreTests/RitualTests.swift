import XCTest
@testable import OpaliaCore

/// Okşama, düşme ve sesler.
final class RitualTests: XCTestCase {
    func testDroppedOrbFallsFromTheTopAndLandsOnce() {
        for count in [1, 30, 360] {
            let dome = DomePhysics(count: count)
            dome.drop(count - 1)
            XCTAssertGreaterThan(dome.positions[count - 1].y, 0.7)
            var landings = 0, firstFrame = 0
            for frame in 1...240 {
                dome.advance()
                if dome.hasLanded { landings += 1; firstFrame = frame }
            }
            XCTAssertEqual(landings, 1)
            XCTAssertGreaterThan(firstFrame, 15, "Düşüş görülecek kadar sürmeli")
            XCTAssertLessThan(dome.positions[count - 1].y, 0.6)
        }
    }

    func testStirEnergyFollowsTheFinger() {
        var touch = StirTouch()
        for _ in 0..<60 { touch.move(0.04); touch.advance(by: 1 / 60) }
        let moving = touch.energy
        XCTAssertGreaterThan(moving, 0.6)
        XCTAssertLessThanOrEqual(moving, 1)
        for _ in 0..<6 { touch.advance(by: 1 / 60) }
        XCTAssertGreaterThan(touch.energy, moving * 0.5, "Ses birden kesilmemeli")
        for _ in 0..<240 { touch.advance(by: 1 / 60) }
        XCTAssertEqual(touch.energy, 0)
    }

    func testGlassLoopsAreSeamless() {
        for loop in [GlassSynth.hum(sampleRate: 44_100), GlassSynth.wash(sampleRate: 44_100)] {
            XCTAssertLessThan(loop.map(abs).max()!, 1)
            let steps = zip(loop, loop.dropFirst()).map { abs($1 - $0) }
            XCTAssertLessThanOrEqual(abs(loop[0] - loop.last!), steps.max()! * 1.05)
        }
    }
}
