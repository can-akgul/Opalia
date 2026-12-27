import OpaliaCore
import UIKit
import XCTest
@testable import Opalia

/// Aynı küre her zaman aynı pikselleri verir.
@MainActor
final class RenderingTests: XCTestCase {
    /// `turns` kadar farklı karıştırılmış, aynı tohumlu küre.
    private func look(_ turns: Int) -> OrbLook {
        let field = ColorField(seed: 7)
        for step in 0..<turns { field.push(at: SIMD2(Float(step % 3) * 0.3 - 0.3, 0), by: SIMD2(0.1, 0.35)) }
        let mix = [(Emotion.joy, 0.5), (.focus, 0.5)].map { ColorShare(potionID: $0.0.rawValue, name: "", color: $0.0.color, ratio: $0.1) }
        return OrbLook(seed: 7, warp: field.pack(), mix: mix)
    }

    private func pixels(_ look: OrbLook?, _ studio: SnapshotStudio) -> Data? { studio.orb(look, size: 96, scale: 1).cgImage?.dataProvider?.data as Data? }

    func testOrbIsDrawnAndRepeatable() throws {
        let first = try XCTUnwrap(pixels(look(4), SnapshotStudio()))
        XCTAssertGreaterThan(Set(first).count, 30, "Boş görüntü")
        XCTAssertEqual(first, pixels(look(4), SnapshotStudio()))
        XCTAssertNotEqual(first, pixels(nil, SnapshotStudio()))
    }

    /// Bir stüdyoda art arda çizilen küreler birbirinin desenini devralmaz.
    func testOrbsDoNotBorrowEachOthersPattern() {
        let shared = SnapshotStudio(), looks = (1...8).map { look($0) }
        let alone = looks.map { pixels($0, SnapshotStudio()) }
        XCTAssertEqual(Set(alone).count, looks.count)
        for (index, look) in looks.enumerated() { XCTAssertEqual(pixels(look, shared), alone[index], "\(index)") }
    }

    func testBottlesAndFurnitureAreDrawn() {
        let studio = SnapshotStudio()
        for shape in BottleShape.allCases {
            let bytes = studio.bottle(Emotion.love.color, shape: shape, width: 60, scale: 1).cgImage?.dataProvider?.data as Data?
            XCTAssertGreaterThan(Set(bytes ?? Data()).count, 30, "\(shape)")
        }
    }
}
