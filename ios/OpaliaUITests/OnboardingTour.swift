import XCTest

/// İlk açılış: sorular ve birlikte doldurulan ilk küre.
final class OnboardingTour: TourCase {
    func testFillsTheFirstOrbTogether() {
        launch("-welcome")
        capture("37-welcome-name", after: 2)
        XCTAssertFalse(app.buttons["welcome-next"].isEnabled, "Ad yazılmadan Devam kapalı olmalı")
        tap("welcome-name")
        app.typeText("Deniz\n")
        let dial = element("age-dial")
        XCTAssertEqual(dial.value as? String, "25")
        Thread.sleep(forTimeInterval: 1)
        dial.coordinate(withNormalizedOffset: CGVector(dx: 0.7, dy: 0.5)).press(forDuration: 0.05, thenDragTo: dial.coordinate(withNormalizedOffset: CGVector(dx: 0.27, dy: 0.5)), withVelocity: .slow, thenHoldForDuration: 0.3)
        capture("38-welcome-age", after: 1)
        XCTAssertNotEqual(dial.value as? String, "25", "Kadran parmakla dönmeli")
        tap("welcome-next")
        capture("39-welcome-ready", after: 1)
        tap("welcome-next")

        XCTAssertTrue(element("guide-pour").exists)
        capture("40-guide-pour", after: 1.6)
        pour("joy", seconds: 2)
        XCTAssertTrue(element("guide-blend").exists)
        capture("41-guide-blend", after: 1.2)
        pour("peace", seconds: 1.6)
        XCTAssertTrue(element("guide-stir").exists)
        capture("42-guide-stir", after: 1.6)
        let orb = element("orb")
        for (from, to) in [((0.25, 0.35), (0.75, 0.65)), ((0.75, 0.35), (0.25, 0.65))] {
            orb.coordinate(withNormalizedOffset: CGVector(dx: from.0, dy: from.1))
                .press(forDuration: 0.05, thenDragTo: orb.coordinate(withNormalizedOffset: CGVector(dx: to.0, dy: to.1)))
        }
        XCTAssertTrue(element("guide-save").exists)
        capture("43-guide-save", after: 1)
        tap("save")
        XCTAssertTrue(element("guide-farewell").exists)
        capture("44-guide-farewell", after: 0.6)
        tap("guide-done")
        XCTAssertTrue(app.buttons["Rafa git"].waitForExistence(timeout: 4), "Anlatım bitince iksir ipucu görünmeli")
        XCTAssertTrue(element("tab-library").exists)
    }

    func testEverythingCanBeSkipped() {
        launch("-welcome", language: "en")
        capture("en-welcome", after: 1.5)
        tap("welcome-skip")
        XCTAssertTrue(element("age-dial").exists)
        Thread.sleep(forTimeInterval: 0.8)
        tap("welcome-skip")
        Thread.sleep(forTimeInterval: 0.8)
        tap("welcome-next")
        XCTAssertTrue(element("guide-pour").exists)
        capture("en-guide", after: 1.6)
        app.buttons["Cancel pouring"].tap()
        XCTAssertTrue(element("add-orb").exists, "Vazgeçince sade ekrana dönmeli")
        XCTAssertFalse(app.descendants(matching: .any).matching(identifier: "guide-pour").firstMatch.exists)
    }
}
