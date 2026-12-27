import XCTest

/// Karıştırma, kaydetme ve kürenin koleksiyona düşüşü.
final class RitualTour: TourCase {
    /// Okşanan küre ışıldar, kaydedilen küre fanusa tepeden düşer.
    func testSavedOrbDropsIntoTheDome() {
        launch("-demo")
        tap("add-orb")
        pour("excitement", seconds: 2)
        pour("peace", seconds: 2)
        let orb = element("orb")
        for (from, to) in [((0.25, 0.4), (0.75, 0.6)), ((0.7, 0.3), (0.3, 0.7))] {
            orb.coordinate(withNormalizedOffset: CGVector(dx: from.0, dy: from.1))
                .press(forDuration: 0.05, thenDragTo: orb.coordinate(withNormalizedOffset: CGVector(dx: to.0, dy: to.1)))
        }
        capture("23-stirred", after: 0.1)
        tap("save")
        Thread.sleep(forTimeInterval: 2.5)
        tap("tab-library")
        app.buttons["Fanus"].tap()
        XCTAssertTrue(element("dome-selection").exists, "Yeni küre düşünce kartı görünmeli")
        capture("24-dome-arrival", after: 0.5)
    }
}
