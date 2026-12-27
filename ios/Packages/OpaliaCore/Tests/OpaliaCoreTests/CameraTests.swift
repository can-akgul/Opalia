import XCTest
@testable import OpaliaCore

/// Fanusun kamerası.
final class CameraTests: XCTestCase {
    func testCameraFliesToAnOrbAndBack() {
        let dome = DomePhysics(count: 200)
        var camera = DomeCamera()
        for index in [0, 57, 199] {
            camera.lock(orbRadius: Double(dome.radius))
            for _ in 0..<240 {
                dome.rotate(yaw: camera.turn(toFace: dome.positions[index], dt: 1 / 60), pitch: 0)
                dome.advance()
                camera.advance(by: 1 / 60, focus: dome.positions[index])
            }
            let seen = camera.place(dome.positions[index])
            XCTAssertEqual(seen.point.x, DomeCamera.focusPoint.x, accuracy: 0.03)
            XCTAssertEqual(seen.point.y, DomeCamera.focusPoint.y, accuracy: 0.03)
            XCTAssertGreaterThan(seen.scale * Double(dome.radius), 0.22, "Yaklaşınca küre rahatça görülmeli")
            XCTAssertGreaterThan(dome.positions[index].z, -0.06, "Küre öne dönmeli")
        }
        camera.reset()
        for _ in 0..<300 { camera.advance(by: 1 / 60, focus: nil) }
        XCTAssertEqual(camera, DomeCamera())
    }

    func testPinchKeepsThePointUnderTheFingers() {
        var camera = DomeCamera()
        let anchor = SIMD2(0.4, -0.3), before = (anchor - camera.offset) / camera.zoom
        camera.zoom(by: 2.5, around: anchor, isImmediate: true)
        let after = (anchor - camera.offset) / camera.zoom
        XCTAssertEqual(before.x, after.x, accuracy: 1e-9)
        XCTAssertEqual(before.y, after.y, accuracy: 1e-9)
    }

    func testOnlyOrbsInFrontOfTheFocusTurnTransparent() {
        var camera = DomeCamera()
        let focus = SIMD3<Float>(0, 0, 0.2), ahead = SIMD3<Float>(0.02, 0, 0.6), behind = SIMD3<Float>(0, 0, -0.4), aside = SIMD3<Float>(0.8, 0, 0.5)
        XCTAssertEqual(camera.opacity(of: ahead, inFrontOf: focus, radius: 0.1), 1)
        camera.lock(orbRadius: 0.1)
        XCTAssertLessThan(camera.opacity(of: ahead, inFrontOf: focus, radius: 0.1), 0.2)
        XCTAssertEqual(camera.opacity(of: behind, inFrontOf: focus, radius: 0.1), 1)
        XCTAssertEqual(camera.opacity(of: aside, inFrontOf: focus, radius: 0.1), 1)
    }
}
