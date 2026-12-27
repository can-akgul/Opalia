import OpaliaCore
import UIKit
import XCTest
@testable import Opalia

/// Bugün düzenlenir; geçmiş yalnızca okunur ya da silinir.
@MainActor
final class DayPanelViewModelTests: XCTestCase {
    private let today = Bench.today

    func testThePastIsReadOnly() {
        let past = Bench.record(today - 1, [(.joy, 0.5), (.love, 0.5)], note: "Eski"), bench = Bench([past]), panel = bench.makeDay(today - 1), before = panel.record
        for mode in [DayPanelViewModel.Mode.editing, .texture, .music] {
            panel.show(mode)
            XCTAssertEqual(panel.mode, .reading)
        }
        panel.note = "Yeni"
        panel.link = "https://example.com"
        panel.setTexture(.frost)
        panel.removeColor(at: 0)
        panel.toggleAmbience(.rain)
        XCTAssertNotNil(before)
        XCTAssertEqual(panel.record, before)
        XCTAssertEqual(bench.storage.records, [today - 1: past])
        XCTAssertEqual(bench.storage.calls, [])
    }

    func testThePastCanBeDeleted() {
        let bench = Bench(daysAgo: [0, 1]), panel = bench.makeDay(today - 1)
        panel.show(.confirmingDelete)
        XCTAssertEqual(panel.mode, .confirmingDelete)
        panel.delete()
        XCTAssertEqual(Array(bench.storage.records.keys), [today])
    }

    func testNoteIsSavedAsItIsTyped() {
        let bench = Bench(daysAgo: [0]), panel = bench.makeDay()
        panel.show(.editing)
        XCTAssertEqual(panel.mode, .editing)
        panel.note = "Sahil"
        XCTAssertEqual(bench.storage.records[today]?.note, "Sahil")
    }

    func testLinkAndAmbienceReplaceEachOther() {
        let bench = Bench(daysAgo: [0]), panel = bench.makeDay()
        func music() -> DayMusic? { bench.storage.records[today]?.music }
        panel.toggleAmbience(.rain)
        XCTAssertEqual(music(), .ambience(.rain))
        XCTAssertEqual(bench.sound.playingAmbience, .rain)
        panel.link = " https://example.com/song "
        XCTAssertEqual(music(), .link("https://example.com/song"))
        XCTAssertNil(bench.sound.playingAmbience)
        panel.toggleAmbience(.ocean)
        XCTAssertEqual(music(), .ambience(.ocean))
        XCTAssertEqual(panel.link, "")
        panel.toggleAmbience(.ocean)
        XCTAssertNil(music())
        XCTAssertNil(bench.sound.playingAmbience)
        panel.link = "x"
        panel.link = "  "
        XCTAssertNil(music())
    }

    func testRemovingAColourRefillsTheOrb() {
        let bench = Bench([Bench.record(today, [(.joy, 0.5), (.love, 0.3), (.peace, 0.2)])]), panel = bench.makeDay()
        panel.removeColor(at: 0)
        XCTAssertEqual(bench.storage.records[today]?.look.mix.map(\.potionID), ["love", "peace"])
        XCTAssertEqual(bench.storage.records[today]?.look.mix.percents, [60, 40])
        panel.removeColor(at: 0)
        panel.removeColor(at: 0)
        XCTAssertEqual(bench.storage.records[today]?.look.mix.percents, [100], "Son renk çıkarılamaz")
    }

    func testTexture() {
        let bench = Bench(daysAgo: 0..<8), panel = bench.makeDay()
        XCTAssertTrue(panel.isUnlocked(.frost))
        XCTAssertFalse(panel.isUnlocked(.gold))
        panel.setTexture(.frost)
        XCTAssertEqual(bench.storage.records[today]?.look.texture, .frost)
    }

    func testPhotoIsLoadedAndRemoved() throws {
        var record = Bench.record()
        record.hasPhoto = true
        let bench = Bench([record])
        try bench.storage.save(UIImage(), for: today)
        let panel = bench.makeDay()
        XCTAssertNotNil(panel.photo)
        panel.removePhoto()
        XCTAssertNil(panel.photo)
        XCTAssertTrue(bench.storage.photos.isEmpty)
        XCTAssertEqual(bench.storage.records[today]?.hasPhoto, false)
    }

    func testClosingStopsTheAmbience() {
        let bench = Bench(daysAgo: [0]), panel = bench.makeDay()
        panel.playPause(.forest)
        XCTAssertEqual(panel.playingAmbience, .forest)
        panel.close()
        XCTAssertNil(panel.playingAmbience)
    }

    func testFullStorageIsTold() {
        let bench = Bench(daysAgo: [0]), panel = bench.makeDay()
        bench.storage.isFull = true
        panel.note = "Sahil"
        XCTAssertNotNil(bench.toaster.message)
    }
}
