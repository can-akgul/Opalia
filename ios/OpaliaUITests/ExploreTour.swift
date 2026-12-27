import XCTest

/// Fanusun içine girip günden güne yürüme.
final class ExploreTour: TourCase {
    private func openDome() {
        launch("-demo", "-demoToday")
        tap("tab-library")
        app.buttons["Fanus"].tap()
        Thread.sleep(forTimeInterval: 5)
    }

    func testFlyToADayAndWalk() {
        openDome()
        element("dome").coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.62)).tap()
        let card = element("dome-selection"), first = card.label
        capture("25-dome-close", after: 4)
        app.buttons["Önceki gün"].tap()
        capture("26-dome-previous-day", after: 4)
        XCTAssertNotEqual(card.label, first, "Bir önceki güne yürümeli")
        app.buttons["Sonraki gün"].tap()
        XCTAssertEqual(card.label, first)
        app.buttons["Fanusun tamamı"].tap()
        XCTAssertTrue(app.buttons["Uzaklaş"].waitForExistence(timeout: 8), "Bütün fanusa dönmeli")
        XCTAssertFalse(card.exists)
    }

    func testWalkAmongTheStarsAndTurn() {
        openDome()
        app.buttons["Takımyıldızı"].tap()
        Thread.sleep(forTimeInterval: 3)
        let dome = element("dome")
        dome.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45)).press(forDuration: 0.05, thenDragTo: dome.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.45)))
        // Dönen takımyıldızda ilk dokunuş boşluğa gelebilir.
        for step in 0..<8 where !app.buttons["dome-selection"].exists {
            dome.coordinate(withNormalizedOffset: CGVector(dx: 0.3 + 0.06 * Double(step), dy: 0.3 + 0.04 * Double(step))).tap()
        }
        capture("27-constellation-close", after: 4)
        XCTAssertTrue(app.buttons["dome-selection"].exists)
        dome.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(element("delete-day").exists, "Yanında durulan küreye dokununca gün açılmalı")
    }
}
