import XCTest

/// Dönem sonu önerisi ve paylaşım çıktıları.
final class ShareTour: TourCase {
    private func show(_ format: String, as name: String, after delay: TimeInterval = 1) {
        app.buttons[format].tap()
        XCTAssertTrue(element("share-ready", timeout: 150).exists, "\(format) hazırlanamadı")
        capture(name, after: delay)
    }

    func testYearRecapIsOfferedOnce() {
        launch("-demo", "-demoDate", "2027-01-01")
        XCTAssertTrue(element("recap").label.contains("2026"))
        capture("28-recap-offer", after: 1.5)
        tap("recap")
        capture("29-year-orb", after: 3.5)
        tap("share")
        show("Arka plan", as: "30-wallpaper-year")
        show("Poster", as: "31-poster-year")
        show("Video", as: "32-video-year", after: 5)
        tap("close-summary")
        XCTAssertTrue(element("recap").label.contains("Aralık"), "Yıldan sonra ay önerilmeli")
        Thread.sleep(forTimeInterval: 1)
        let dismiss = element("dismiss-recap")
        print("dismiss-recap hittable:", dismiss.isHittable)
        dismiss.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertFalse(app.buttons["recap"].waitForExistence(timeout: 2), "Kapatılan öneri geri gelmemeli")
    }

    func testMonthOutputs() {
        launch("-demo", "-demoToday", language: "en")
        tap("tab-library")
        capture("33-calendar-summaries", after: 1.5)
        tap("month-summary")
        Thread.sleep(forTimeInterval: 3)
        tap("share")
        show("Wallpaper", as: "34-wallpaper-month")
        show("Poster", as: "35-poster-month")
        show("Video", as: "36-video-month", after: 3)
    }
}
