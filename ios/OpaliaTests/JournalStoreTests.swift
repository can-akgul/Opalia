import OpaliaCore
import UIKit
import XCTest
@testable import Opalia

/// Tek doğruluk kaynağı: bellekteki arşiv ile depo hep aynı şeyi söyler.
@MainActor
final class JournalStoreTests: XCTestCase {
    private let today = Bench.today

    func testLoadsTheArchive() {
        let store = Bench(daysAgo: [0, 1, 5]).store
        XCTAssertEqual(store.journal.count, 3)
        XCTAssertEqual(store.todayRecord?.day, today)
    }

    func testSavingWritesTheRecordAndRemembersTheTexture() {
        let bench = Bench()
        var record = Bench.record()
        record.look.texture = .frost
        bench.store.save(record)
        XCTAssertEqual(bench.storage.records, [today: record])
        XCTAssertEqual(bench.storage.settings.lastTexture, .frost)
        bench.store.save(record)
        XCTAssertEqual(bench.storage.calls.filter { $0 == .saveSettings }.count, 1, "Doku değişmediyse tercihler yeniden yazılmaz")
    }

    func testDeletingAlsoRemovesThePhoto() {
        let bench = Bench(daysAgo: [0, 1])
        bench.store.setPhoto(UIImage(), for: today)
        bench.store.delete(today)
        XCTAssertNil(bench.store.todayRecord)
        XCTAssertNil(bench.storage.records[today])
        XCTAssertTrue(bench.storage.photos.isEmpty)
        XCTAssertEqual(bench.store.journal.count, 1)
    }

    func testStorageErrorIsReportedUntilTheNextGoodWrite() {
        let bench = Bench()
        bench.storage.isFull = true
        bench.store.save(Bench.record())
        XCTAssertTrue(bench.store.hasStorageError)
        XCTAssertNotNil(bench.store.todayRecord, "Yazılamayan küre ekrandan kaybolmaz")
        bench.storage.isFull = false
        bench.store.save(Bench.record())
        XCTAssertFalse(bench.store.hasStorageError)
    }

    /// Küçük bir tercih dosyası sığsa bile yazılamayan kürenin hatası gizlenmez.
    func testErrorBelongsToTheOrbNotTheSettings() {
        let bench = Bench()
        bench.storage.isFull = true
        var record = Bench.record()
        record.look.texture = .frost
        bench.store.save(record)
        XCTAssertEqual(bench.storage.calls.last, .saveDay(today))
        XCTAssertTrue(bench.store.hasStorageError)
    }

    func testUpdateWritesOnlyRealChanges() {
        let bench = Bench()
        bench.store.update { $0.isSoundOn = true }
        XCTAssertEqual(bench.storage.calls, [])
        bench.store.update { $0.isSoundOn = false }
        XCTAssertFalse(bench.storage.settings.isSoundOn)
    }

    func testFailedUpdateChangesNothing() {
        struct Refusal: Error {}
        let bench = Bench()
        XCTAssertThrowsError(try bench.store.update {
            $0.isSoundOn = false
            throw Refusal()
        })
        XCTAssertTrue(bench.store.settings.isSoundOn)
        XCTAssertEqual(bench.storage.calls, [])
    }

    func testChangingAPotionRecoloursPastOrbs() {
        let bench = Bench(daysAgo: [0, 40]), mint = HexColor(0x5FE0C0), written = bench.storage.records
        bench.store.update { $0.shelf.edit("joy", name: "Keyif", color: mint) }
        for record in bench.store.journal.all {
            XCTAssertEqual(record.look.mix.map(\.color), [mint])
            XCTAssertEqual(record.look.mix.map(\.name), ["Keyif"])
        }
        XCTAssertEqual(bench.storage.records, written, "Diskteki kayıt döküldüğü günkü haliyle kalır")
        XCTAssertEqual(Bench(storage: bench.storage).store.todayRecord?.look.mix.first?.color, mint, "Yeniden açılınca da yeni renk")
        bench.store.update { $0.shelf.restoreDefaults() }
        XCTAssertEqual(bench.store.todayRecord?.look.mix.first?.color, bench.store.shelf["joy"]?.color)
    }

    func testMidnight() {
        let bench = Bench()
        XCTAssertFalse(bench.store.refreshToday())
        bench.clock.today = today + 1
        XCTAssertTrue(bench.store.refreshToday())
        XCTAssertEqual(bench.store.today, today + 1)
    }

    func testTexturesOpenWithTheBestStreak() {
        func unlocked(_ bench: Bench) -> [Bool] { OrbTexture.allCases.map { bench.store.isUnlocked($0) } }
        XCTAssertEqual(unlocked(Bench()), [true, false, false])
        // Seri bozulsa da açılan doku açık kalır.
        XCTAssertEqual(unlocked(Bench(daysAgo: 20..<27)), [true, true, false])
        XCTAssertEqual(unlocked(Bench(daysAgo: 0..<30)), [true, true, true])
    }
}
