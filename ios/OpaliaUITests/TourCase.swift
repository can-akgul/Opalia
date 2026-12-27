import XCTest

/// Ekran turlarının ortak adımları: açma, dokunma, dökme ve görüntü alma.
/// Görüntüler `SCREENSHOT_DIR` ortam değişkenindeki klasöre yazılır.
class TourCase: XCTestCase {
    let app = XCUIApplication()

    override func setUp() { continueAfterFailure = false }

    func launch(_ options: String..., language: String = "tr") {
        app.launchArguments = options + ["-AppleLanguages", "(\(language))", "-AppleLocale", ["tr": "tr_TR", "de": "de_DE"][language] ?? "en_US"]
        app.launch()
    }

    func capture(_ name: String, after delay: TimeInterval = 0.8) {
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

    func element(_ id: String, timeout: TimeInterval = 12, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        let element = app.descendants(matching: .any).matching(identifier: id).firstMatch
        XCTAssertTrue(element.waitForExistence(timeout: timeout), "\(id) bulunamadı", file: file, line: line)
        return element
    }

    func tap(_ id: String, file: StaticString = #filePath, line: UInt = #line) { element(id, file: file, line: line).tap() }

    var shelfIsOpen: Bool { app.descendants(matching: .any).matching(identifier: "bottle-joy").firstMatch.exists }

    func pour(_ emotion: String, seconds: TimeInterval) {
        element("bottle-\(emotion)").press(forDuration: seconds)
        Thread.sleep(forTimeInterval: 1.6)
    }
}
