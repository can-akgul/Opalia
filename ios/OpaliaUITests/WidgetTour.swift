import XCTest

/// Dört widget gerçekten ana ekrana eklenir. Uygulama önce örnek arşivle açılıp küreleri bırakır.
final class WidgetTour: TourCase {
    private let home = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    private func button(_ names: String..., timeout: TimeInterval = 8) -> XCUIElement? {
        let found = home.buttons.matching(NSPredicate(format: "label IN %@", names)).firstMatch
        return found.waitForExistence(timeout: timeout) ? found : nil
    }

    /// Takılırsa sebebi görülsün: ekranın görüntüsü ve öğe ağacı.
    private func record(_ step: String) {
        capture("widget-\(step)", after: 0)
        guard let folder = ProcessInfo.processInfo.environment["SCREENSHOT_DIR"] else { return }
        try? home.debugDescription.write(toFile: "\(folder)/widget-\(step).txt", atomically: true, encoding: .utf8)
    }

    /// Galeride Opalia'nın sayfaları: gün, hafta (2), ay, ikili (2).
    private func addWidget(page: Int) throws {
        if button("Edit", timeout: 1) == nil {
            home.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72)).press(forDuration: 2)
        }
        try XCTUnwrap(button("Edit"), "Ana ekran düzenlemeye geçmedi").tap()
        try XCTUnwrap(button("Add Widget"), "Widget menüsü açılmadı").tap()
        // Uygulama Arşivi'nin arama kutusu da ağaçtadır; galerininki seçilir.
        let search = home.searchFields.matching(NSPredicate(format: "identifier != 'dewey-search-field'")).firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 10), "Galeri açılmadı")
        Thread.sleep(forTimeInterval: 2.5)
        record("gallery-\(page)")
        search.tap()
        // Simülatörde donanım klavyesi bağlıdır, ekran klavyesi çıkmaz; yalnızca odağa bakılır.
        let focused = home.descendants(matching: .any).matching(NSPredicate(format: "hasKeyboardFocus == 1")).firstMatch
        if focused.waitForExistence(timeout: 5) { home.typeText("Opalia") }
        Thread.sleep(forTimeInterval: 2)
        record("search-\(page)")
        let named = NSPredicate(format: "label BEGINSWITH 'Opalia' AND elementType != %lu", XCUIElement.ElementType.icon.rawValue)
        let cells = home.cells.matching(named), result = cells.firstMatch.exists ? cells.firstMatch : home.descendants(matching: .any).matching(named).firstMatch
        for _ in 0..<6 where !(result.exists && result.isHittable) {
            home.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8)).press(forDuration: 0.05, thenDragTo: home.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35)))
            Thread.sleep(forTimeInterval: 1)
        }
        if !result.exists { record("missing-\(page)") }
        XCTAssertTrue(result.exists, "Opalia galeride yok")
        result.tap()
        Thread.sleep(forTimeInterval: 2)
        record("sizes-\(page)")
        for _ in 0..<page {
            home.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.55)).press(forDuration: 0.05, thenDragTo: home.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.55)))
            Thread.sleep(forTimeInterval: 1)
        }
        capture("46-widget-gallery-\(page)")
        let add = home.buttons.matching(NSPredicate(format: "label CONTAINS 'Add Widget'")).firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 5), "Ekle düğmesi yok")
        add.tap()
        Thread.sleep(forTimeInterval: 1.5)
    }

    func testWidgetsOnTheHomeScreen() throws {
        launch("-demo", "-demoToday", "-demoPairing", "poured", language: "en")
        capture("47-widget-source", after: 6)
        XCUIDevice.shared.press(.home)
        Thread.sleep(forTimeInterval: 2)
        for page in [0, 2, 3, 5] { try addWidget(page: page) }
        button("Done")?.tap()
        capture("48-widgets-home", after: 4)
    }
}
