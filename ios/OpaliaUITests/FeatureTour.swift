import XCTest

/// Her özelliği gerçek kullanıcı gibi gezer ve ekran görüntüsünü alır.
/// Görüntüler `SCREENSHOT_DIR` ortam değişkenindeki klasöre yazılır.
final class FeatureTour: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() { continueAfterFailure = false }

    private func launch(_ options: String..., language: String = "tr") {
        app.launchArguments = options + ["-AppleLanguages", "(\(language))", "-AppleLocale", ["tr": "tr_TR", "de": "de_DE"][language] ?? "en_US"]
        app.launch()
    }

    private func capture(_ name: String, after delay: TimeInterval = 0.8) {
        Thread.sleep(forTimeInterval: delay)
        let shot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: shot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        guard let folder = ProcessInfo.processInfo.environment["SCREENSHOT_DIR"] else { return }
        try? FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        try? shot.pngRepresentation.write(to: URL(fileURLWithPath: folder).appendingPathComponent("\(name).png"))
    }

    private func element(_ id: String, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        let element = app.descendants(matching: .any).matching(identifier: id).firstMatch
        XCTAssertTrue(element.waitForExistence(timeout: 12), "\(id) bulunamadı", file: file, line: line)
        return element
    }

    private func tap(_ id: String, file: StaticString = #filePath, line: UInt = #line) { element(id, file: file, line: line).tap() }

    private var shelfIsOpen: Bool { app.descendants(matching: .any).matching(identifier: "bottle-joy").firstMatch.exists }

    private func pour(_ emotion: String, seconds: TimeInterval) {
        element("bottle-\(emotion)").press(forDuration: seconds)
        Thread.sleep(forTimeInterval: 1.6)
    }

    // MARK: Bugün

    func testPourStirAndSave() {
        launch("-demo")
        capture("01-today-empty", after: 2)
        XCTAssertFalse(shelfIsOpen, "Boş günde raf kendiliğinden açılmamalı")
        tap("orb")
        capture("22-pour-shelf", after: 1.2)
        app.buttons["Dökümden vazgeç"].tap()
        XCTAssertTrue(element("add-orb").exists, "Vazgeçince sade ekrana dönmeli")
        XCTAssertFalse(shelfIsOpen)
        tap("add-orb")
        pour("joy", seconds: 2.2)
        pour("peace", seconds: 2)
        pour("love", seconds: 1.8)
        let orb = element("orb")
        orb.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.45)).press(forDuration: 0.05, thenDragTo: orb.coordinate(withNormalizedOffset: CGVector(dx: 0.72, dy: 0.62)))
        capture("02-pouring")
        tap("save")
        capture("03-today-saved", after: 2.5)

        tap("orb")
        XCTAssertTrue(element("edit-day").exists)
        XCTAssertFalse(app.descendants(matching: .any).matching(identifier: "note").firstMatch.exists, "Panel salt okunur açılmalı")
        tap("edit-day")
        element("note").tap()
        app.typeText("Akşam sahilde yürüdük, her şey yavaşladı.")
        tap("done-editing")
        XCTAssertTrue(app.staticTexts["Akşam sahilde yürüdük, her şey yavaşladı."].waitForExistence(timeout: 5))
        capture("04-day-panel")
        tap("edit-day")
        capture("05-day-editing")
        tap("done-editing")
        tap("delete-day")
        tap("confirm-delete")
        tap("add-orb")
        XCTAssertTrue(element("bottle-joy").exists, "Silinen gün yeniden dökülebilmeli")
    }

    func testFirstLaunch() {
        launch("-empty")
        tap("add-orb")
        XCTAssertTrue(element("bottle-joy").exists)
        pour("hope", seconds: 1.2)
        tap("save")
        Thread.sleep(forTimeInterval: 2)
        XCTAssertTrue(element("tab-library").exists)
    }

    // MARK: Kütüphane

    func testCalendar() {
        launch("-demo", "-demoToday")
        tap("tab-library")
        capture("06-calendar", after: 1.5)
        tap("previous-month")
        Thread.sleep(forTimeInterval: 1.6)
        let calendar = element("calendar")
        // Yaprak yarıdayken görüntü almak için parmak basılı tutulur.
        let from = calendar.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72)), to = calendar.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.60))
        let held = expectation(description: "yaprak")
        DispatchQueue.global().asyncAfter(deadline: .now() + 2.2) {
            let shot = XCUIScreen.main.screenshot()
            DispatchQueue.main.async {
                if let folder = ProcessInfo.processInfo.environment["SCREENSHOT_DIR"] {
                    try? shot.pngRepresentation.write(to: URL(fileURLWithPath: folder).appendingPathComponent("07-calendar-flip.png"))
                }
                held.fulfill()
            }
        }
        from.press(forDuration: 0.1, thenDragTo: to, withVelocity: 220, thenHoldForDuration: 2.5)
        wait(for: [held], timeout: 20)
        Thread.sleep(forTimeInterval: 1.2)
        tap("month-summary")
        capture("08-month-summary", after: 3)
        tap("share")
        capture("09-share-card", after: 2)
        tap("close-summary")
    }

    func testPastDayIsReadOnly() {
        launch("-demo", "-demoToday")
        tap("tab-library")
        _ = element("calendar")
        let day = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'day-' AND value == 'Küre var'")).firstMatch
        XCTAssertTrue(day.waitForExistence(timeout: 8))
        day.tap()
        XCTAssertTrue(element("delete-day").exists)
        XCTAssertFalse(app.descendants(matching: .any).matching(identifier: "edit-day").firstMatch.exists, "Geçmiş gün düzenlenememeli")
        capture("18-past-day", after: 1.2)
        tap("close-panel")
    }

    func testDome() {
        launch("-demo", "-demoToday")
        tap("tab-library")
        app.buttons["Fanus"].tap()
        capture("10-dome", after: 5)
        app.buttons["Takımyıldızı"].tap()
        capture("11-constellation", after: 3)
    }

    func testMonthlyDome() {
        launch("-demo", "-demoToday")
        tap("tab-library")
        app.buttons["Fanus"].tap()
        app.buttons["Ay"].tap()
        capture("20-dome-month", after: 4)
        let pill = app.buttons["Tümü"].frame.width
        app.buttons["Önceki"].tap()
        XCTAssertEqual(app.buttons["Tümü"].frame.width, pill, accuracy: 1, "Kapsam düğmeleri kısalmamalı")
        capture("21-dome-previous-month", after: 4)
        let previous = Calendar.current.date(byAdding: .month, value: -1, to: Calendar.current.dateInterval(of: .month, for: .now)!.start)!
        let title = previous.formatted(.dateTime.month(.abbreviated).locale(Locale(identifier: "tr_TR")))
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch.exists, "Önceki aya geçmeli")
    }

    func testPotions() {
        launch("-demo")
        tap("tab-library")
        app.buttons["İksirler"].tap()
        capture("12-potions", after: 1.2)
        tap("open-palettes")
        Thread.sleep(forTimeInterval: 0.9) // panel yerine otursun
        let sunset = app.buttons["Gün Batımı"]
        sunset.tap()
        capture("19-palettes", after: 1.2)
        XCTAssertTrue(sunset.isSelected, "Dokunulan palet seçilmeli")
        tap("close-panel")
        Thread.sleep(forTimeInterval: 0.8)
        tap("new-potion")
        capture("13-potion-editor", after: 1.2)
        tap("close-panel")
    }

    // MARK: Profil

    func testProfile() {
        launch("-demo", "-demoToday", "-demoPairing", "poured")
        tap("tab-profile")
        capture("14-profile", after: 1.5)
        app.swipeUp()
        capture("15-settings", after: 1)
    }

    func testPartnerIsVeiled() {
        launch("-demo", "-demoPairing", "poured")
        tap("tab-profile")
        XCTAssertTrue(app.staticTexts["Partnerin doldurdu"].waitForExistence(timeout: 5))
        capture("16-partner-veiled", after: 1.2)
        app.buttons["Küreni doldur"].tap()
        XCTAssertTrue(element("bottle-joy").exists, "Düğme doğrudan döküme götürmeli")
    }

    // MARK: Dil

    func testEnglish() {
        launch("-demo", "-demoToday", "-demoPairing", "poured", language: "en")
        tap("tab-library")
        capture("en-calendar", after: 1.5)
        app.buttons["Dome"].tap()
        app.buttons["Month"].tap()
        capture("en-dome-month", after: 4)
        app.buttons["Potions"].tap()
        tap("open-palettes")
        capture("en-palettes", after: 1.2)
        tap("close-panel")
        tap("tab-profile")
        capture("en-profile", after: 1.5)
        tap("tab-today")
        tap("orb")
        capture("en-day-panel", after: 1.2)
    }

    /// Türkçe olmayan her telefonda metinler de tarihler de İngilizce olmalı.
    func testOtherLanguagesFallBackToEnglish() {
        launch("-demo", language: "de")
        XCTAssertTrue(app.staticTexts["How did today feel?"].waitForExistence(timeout: 8))
        let month = Date.now.formatted(.dateTime.month(.wide).locale(Locale(identifier: "en_DE")))
        let weekday = Date.now.formatted(.dateTime.weekday(.wide).locale(Locale(identifier: "en_DE")))
        let header = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@ AND label CONTAINS %@", month, weekday)).firstMatch
        XCTAssertTrue(header.exists, "Tarih İngilizce olmalı")
        capture("17-english")
    }
}
