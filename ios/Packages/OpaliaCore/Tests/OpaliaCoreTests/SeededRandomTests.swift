import XCTest
@testable import OpaliaCore

final class SeededRandomTests: XCTestCase {
    /// Kürelerin deseni bu diziden doğar; dizi değişirse eski günler başka görünür.
    func testSequenceIsFrozen() {
        var random = SeededRandom(seed: 1)
        let values = (0..<3).map { _ in (random.unit() * 1e6).rounded() / 1e6 }
        XCTAssertEqual(values, [0.627074, 0.002736, 0.527447])
    }

    func testValuesStayInRangeAndSpread() {
        var random = SeededRandom(seed: 99), sum = 0.0
        for _ in 0..<10_000 {
            let value = random.unit()
            XCTAssertTrue((0..<1).contains(value))
            sum += value
        }
        XCTAssertEqual(sum / 10_000, 0.5, accuracy: 0.02)
    }

    func testGeneratorProtocolIsDeterministic() {
        var a = SeededRandom(seed: 5), b = SeededRandom(seed: 5)
        XCTAssertEqual((0..<20).map { _ in Int.random(in: 0..<100, using: &a) }, (0..<20).map { _ in Int.random(in: 0..<100, using: &b) })
    }
}
