import XCTest
@testable import OpaliaCore

/// Paylaşım yerleşimleri ve filmde dolan fanus.
final class ShareTests: XCTestCase {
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
}
