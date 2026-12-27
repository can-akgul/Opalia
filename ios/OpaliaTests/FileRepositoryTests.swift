import OpaliaCore
import UIKit
import XCTest
@testable import Opalia

/// Gerçek dosyalarla, geçici bir klasörde.
final class FileRepositoryTests: XCTestCase {
    private var root: URL!
    private var files: FileRepository!
    private let today = DayKey(year: 2026, month: 12, day: 27)

    override func setUpWithError() throws {
        root = URL.temporaryDirectory.appending(path: "opalia-tests-\(UUID().uuidString)")
        files = FileRepository(root: root)
    }

    override func tearDownWithError() throws { try FileManager.default.removeItem(at: root) }

    private func record(_ day: DayKey) -> DayRecord {
        let mix = [ColorShare(potionID: "joy", name: "Neşe", color: HexColor(0xFFD166), ratio: 1)]
        return DayRecord(day: day, look: OrbLook(seed: 7, warp: Data([1, 2, 3]), mix: mix, texture: .frost), note: "Rüzgâr", music: .ambience(.rain), hasPhoto: true)
    }

    func testStartsEmpty() {
        XCTAssertEqual(files.loadRecords(), [])
        XCTAssertNil(files.loadDraft())
        XCTAssertNil(files.photo(for: today))
        XCTAssertEqual(files.loadSettings(), AppSettings())
    }

    func testRecordsSurviveARestart() throws {
        try files.save(record(today))
        try files.save(record(today - 1))
        XCTAssertEqual(Set(FileRepository(root: root).loadRecords()), [record(today), record(today - 1)])
        try files.delete(today)
        XCTAssertEqual(FileRepository(root: root).loadRecords(), [record(today - 1)])
    }

    func testDeletingTwiceIsHarmless() throws {
        XCTAssertNoThrow(try files.delete(today))
        XCTAssertNoThrow(try files.deletePhoto(for: today))
        XCTAssertNoThrow(try files.saveDraft(nil))
    }

    func testABrokenDayDoesNotTakeOthersWithIt() throws {
        try files.save(record(today))
        try files.save(record(today - 1))
        try Data("{ yarım".utf8).write(to: root.appending(path: "days/\(today).json"))
        XCTAssertEqual(files.loadRecords(), [record(today - 1)])
    }

    func testDraft() throws {
        try files.saveDraft(record(today))
        XCTAssertEqual(FileRepository(root: root).loadDraft(), record(today))
        XCTAssertEqual(files.loadRecords(), [], "Taslak arşivde görünmez")
        try files.saveDraft(nil)
        XCTAssertNil(files.loadDraft())
    }

    func testSettingsSurviveARestart() throws {
        var settings = AppSettings()
        settings.isSoundOn = false
        settings.reminderMinute = 1290
        settings.domeScope = .month
        settings.shelf.add(name: "Tatlı Telaş", color: HexColor(0x5FE0C0), id: "x")
        try files.save(settings)
        XCTAssertEqual(FileRepository(root: root).loadSettings(), settings)
    }

    /// Yeni sürümde eklenen ya da okunamayan bir alan diğer tercihleri silmez.
    func testMissingAndBrokenSettingsFallBackOneByOne() throws {
        try Data(#"{"isSoundOn":false,"domeScope":"century"}"#.utf8).write(to: root.appending(path: "settings.json"))
        let settings = files.loadSettings()
        XCTAssertFalse(settings.isSoundOn)
        XCTAssertEqual(settings.domeScope, .year)
        XCTAssertEqual(settings.shelf, PotionShelf())
        XCTAssertNil(settings.reminderMinute)
    }

    func testPhoto() throws {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let image = UIGraphicsImageRenderer(size: CGSize(width: 40, height: 30), format: format).image { UIColor.orange.setFill(); $0.fill(CGRect(x: 0, y: 0, width: 40, height: 30)) }
        try files.save(image, for: today)
        XCTAssertEqual(files.photo(for: today)?.size, CGSize(width: 40, height: 30))
        try files.deletePhoto(for: today)
        XCTAssertNil(files.photo(for: today))
    }

    func testArchiveStaysOutOfBackups() throws {
        XCTAssertEqual(try root.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup, true)
    }
}
