import OpaliaCore
import XCTest
@testable import Opalia

/// Günün ritüeli: dökme, karıştırma, kaydetme ve yarıda kalma.
@MainActor
final class TodayViewModelTests: XCTestCase {
    private let slot = CGRect(x: 330, y: 20, width: 34, height: 34)

    /// Rafı açık bir bugün ekranı.
    private func open(_ bench: Bench) -> TodayViewModel {
        let today = bench.makeToday()
        today.startPouring()
        return today
    }

    // MARK: Açılış

    func testEmptyDayOpensWithoutTheShelf() {
        let bench = Bench(), today = bench.makeToday()
        XCTAssertEqual(today.phase, .empty)
        XCTAssertTrue(today.isFirstOrb)
        bench.pour(0, into: today)
        XCTAssertEqual(today.mix, [], "Raf kapalıyken şişe kalkmaz")
        XCTAssertEqual(bench.sound.effects, [])
    }

    func testFullDayOpensWithItsOrb() {
        let bench = Bench([Bench.record(Bench.today, [(.joy, 0.7), (.love, 0.3)])]), today = bench.makeToday()
        XCTAssertEqual(today.phase, .done)
        XCTAssertEqual(today.mix.percents, [70, 30])
        XCTAssertFalse(today.canUndo)
    }

    func testLockedTextureFallsBackToGlass() {
        var settings = AppSettings()
        settings.lastTexture = .gold
        XCTAssertEqual(Bench(storage: FakeStorage(settings: settings)).makeToday().scene.texture, .glass)
        let loyal = (1...30).map { Bench.record(Bench.today - $0) }
        XCTAssertEqual(Bench(storage: FakeStorage(records: loyal, settings: settings)).makeToday().scene.texture, .gold)
    }

    func testMotionSensorIsReleased() {
        let bench = Bench(), today = bench.makeToday()
        today.appear()
        XCTAssertEqual(bench.motion.users, 1)
        today.disappear()
        XCTAssertEqual(bench.motion.users, 0)
    }

    // MARK: Döküm

    func testPouringFollowsTheBottle() {
        let bench = Bench(), today = open(bench)
        today.press(today.potions[0], from: CGRect(x: 24, y: 640, width: 52, height: 90))
        XCTAssertEqual(today.airbornePotion, today.potions[0].id)
        bench.run(0.6, today.render)
        XCTAssertTrue(bench.sound.isPouring)
        XCTAssertTrue(bench.haptics.isPouring)
        today.release()
        bench.run(0.8, today.render)
        XCTAssertFalse(bench.sound.isPouring)
        XCTAssertFalse(bench.haptics.isPouring)
        XCTAssertNil(today.airbornePotion)
        XCTAssertEqual(bench.sound.pourCount, 1)
        XCTAssertEqual(bench.sound.effects.first, .pop)
        XCTAssertEqual(bench.sound.effects.last, .clink)
        XCTAssertEqual(today.mix.percents, [100])
    }

    func testColoursShareTheOrb() {
        let bench = Bench(), today = open(bench)
        bench.pour(0, into: today)
        bench.pour(3, into: today)
        XCTAssertEqual(today.mix.map(\.potionID), [today.potions[0].id, today.potions[3].id])
        XCTAssertEqual(today.mix.percents.reduce(0, +), 100)
        today.undo()
        bench.run(0.1, today.render)
        XCTAssertEqual(today.mix.map(\.potionID), [today.potions[0].id])
        today.undo()
        bench.run(0.1, today.render)
        XCTAssertEqual(today.mix, [])
        XCTAssertFalse(today.canUndo)
    }

    func testSeventhColourIsRefused() {
        let bench = Bench(), today = open(bench)
        for index in 0..<6 { bench.pour(index, into: today, seconds: 0.2) }
        XCTAssertEqual(today.mix.count, 6)
        bench.pour(6, into: today)
        XCTAssertEqual(today.mix.count, 6)
        XCTAssertEqual(today.refusal.potion, today.potions[6].id)
        XCTAssertEqual(bench.haptics.warnings, 1)
        XCTAssertNotNil(bench.toaster.message)
        bench.pour(2, into: today)
        XCTAssertEqual(bench.haptics.warnings, 1, "Küredeki bir renk yeniden dökülebilir")
    }

    // MARK: Karıştırma

    func testStirringSoundsOnlyWhileTheFingerMoves() {
        let bench = Bench(), today = open(bench)
        bench.pour(0, into: today)
        bench.pour(1, into: today)
        let center = today.scene.layout.orb.center, mix = today.mix.percents
        for step in 0..<12 {
            today.stir(at: CGPoint(x: center.x - 50 + CGFloat(step) * 9, y: center.y))
            bench.run(1 / 60, today.render)
        }
        XCTAssertTrue(bench.sound.isStirring)
        XCTAssertTrue(bench.haptics.isStirring)
        bench.run(2.5, today.render)
        XCTAssertFalse(bench.sound.isStirring, "Duran parmakta ses söner")
        XCTAssertFalse(bench.haptics.isStirring)
        today.endStir()
        XCTAssertEqual(bench.sound.stirCount, 1)
        XCTAssertEqual(today.mix.percents, mix, "Karıştırmak oranları değiştirmez")
    }

    func testStirringOutsideOrEmptyDoesNothing() {
        let bench = Bench(), today = open(bench), center = today.scene.layout.orb.center
        bench.run(0.1, today.render)
        today.stir(at: center)
        today.stir(at: CGPoint(x: center.x + 30, y: center.y))
        today.endStir()
        bench.run(0.1, today.render)
        XCTAssertFalse(today.canUndo)
        XCTAssertEqual(bench.sound.stirCount, 0)
    }

    // MARK: Kayıt

    func testSavingStoresTheOrbWhenItLands() async throws {
        let bench = Bench(), today = open(bench)
        bench.pour(0, into: today)
        today.save(to: slot)
        XCTAssertEqual(today.phase, .done)
        XCTAssertNil(bench.store.todayRecord, "Küre daha havada")
        XCTAssertEqual(bench.storage.draft?.day, Bench.today, "Uçarken kapanırsa taslaktan döner")
        bench.run(2, today.render)

        let record = try XCTUnwrap(bench.storage.records[Bench.today])
        XCTAssertEqual(record.look.mix.map(\.potionID), [today.potions[0].id])
        XCTAssertNil(bench.storage.draft)
        XCTAssertEqual(bench.store.arrival, Bench.today)
        XCTAssertEqual(bench.haptics.ticks, 1)
        XCTAssertEqual(bench.haptics.successes, 1)
        await eventually { bench.pairing.shared.count == 1 }
        XCTAssertEqual(bench.pairing.shared, [PartnerPayload(sharing: record)])
    }

    func testShelfTipIsShownOnce() {
        let bench = Bench(), today = open(bench)
        bench.pour(0, into: today)
        today.save(to: slot)
        bench.run(2, today.render)
        XCTAssertTrue(today.showsShelfTip)
        XCTAssertTrue(bench.storage.settings.hasSeenShelfTip)
        let old = Bench(daysAgo: [1]), again = open(old)
        old.pour(0, into: again)
        again.save(to: slot)
        old.run(2, again.render)
        XCTAssertFalse(again.showsShelfTip)
    }

    func testLeavingTheScreenFinishesTheSave() {
        let bench = Bench(), today = open(bench)
        bench.pour(0, into: today)
        today.save(to: slot)
        today.disappear()
        XCTAssertNotNil(bench.storage.records[Bench.today])
        bench.run(2, today.render)
        XCTAssertEqual(bench.storage.calls.filter { $0 == .saveDay(Bench.today) }.count, 1)
    }

    func testEmptyOrbCannotBeSaved() {
        let bench = Bench(), today = open(bench)
        today.save(to: slot)
        XCTAssertEqual(today.phase, .pouring)
        XCTAssertEqual(bench.storage.calls, [])
    }

    func testAddingToTodayKeepsTheNote() {
        let bench = Bench([Bench.record(note: "Rüzgâr")]), today = open(bench)
        bench.pour(1, into: today)
        today.save(to: slot)
        bench.run(2, today.render)
        XCTAssertEqual(bench.storage.records[Bench.today]?.note, "Rüzgâr")
        XCTAssertEqual(bench.storage.records[Bench.today]?.look.mix.count, 2)
    }

    /// Telefon kayıt uçuşu sırasında dolarsa: uyarı görünür ve küre taslaktan geri gelir.
    func testFullStorageIsToldAndKeepsTheDraft() {
        let bench = Bench(), today = open(bench)
        bench.pour(0, into: today)
        today.save(to: slot)
        bench.storage.isFull = true
        bench.run(2, today.render)
        XCTAssertTrue(bench.store.hasStorageError)
        XCTAssertNotNil(bench.toaster.message)
        XCTAssertEqual(bench.storage.draft?.day, Bench.today)
        bench.storage.isFull = false
        XCTAssertEqual(Bench(storage: bench.storage).makeToday().mix.map(\.potionID), today.mix.map(\.potionID))
    }

    // MARK: Vazgeçme

    func testLeavingAsksOnlyWhenSomethingWouldBeLost() {
        let bench = Bench(), today = open(bench)
        today.leave()
        XCTAssertFalse(today.isAskingDiscard)
        XCTAssertEqual(today.phase, .empty)
        today.startPouring()
        bench.pour(0, into: today)
        today.leave()
        XCTAssertTrue(today.isAskingDiscard)
        XCTAssertEqual(today.phase, .pouring)
        today.discard()
        XCTAssertEqual(today.phase, .empty)
        XCTAssertEqual(today.mix, [])
        XCTAssertTrue(bench.storage.records.isEmpty)
    }

    func testDeletingElsewhereEmptiesTheScreen() {
        let bench = Bench(daysAgo: [0]), today = bench.makeToday()
        bench.store.delete(Bench.today)
        today.syncWithStore()
        XCTAssertEqual(today.phase, .empty)
        XCTAssertEqual(today.mix, [])
    }

    func testNewPotionColourReachesTodaysOrb() {
        let bench = Bench(daysAgo: [0]), today = bench.makeToday(), mint = HexColor(0x5FE0C0)
        bench.store.update { $0.shelf.edit("joy", name: nil, color: mint) }
        today.syncWithStore()
        XCTAssertEqual(today.mix.map(\.color), [mint])
        bench.store.update { $0.shelf.edit("joy", name: "Keyif", color: mint) }
        today.syncWithStore()
        XCTAssertEqual(today.mix.map(\.name), ["Keyif"])
    }

    // MARK: Yarıda kalma

    func testDraftComesBackInTheNewColour() {
        let bench = Bench(storage: FakeStorage(draft: Bench.record())), mint = HexColor(0x5FE0C0)
        bench.store.update { $0.shelf.edit("joy", name: nil, color: mint) }
        XCTAssertEqual(bench.makeToday().mix.map(\.color), [mint])
    }

    func testUnfinishedPourComesBackAfterARestart() {
        let bench = Bench(), today = open(bench)
        bench.pour(0, into: today)
        bench.pour(2, into: today)
        today.enterBackground()
        XCTAssertTrue(bench.storage.records.isEmpty, "Yarım küre arşive girmez")
        let reopened = Bench(storage: bench.storage).makeToday()
        XCTAssertEqual(reopened.phase, .pouring)
        XCTAssertEqual(reopened.mix.map(\.potionID), today.mix.map(\.potionID))
        XCTAssertEqual(reopened.mix.percents, today.mix.percents)
    }

    func testYesterdaysDraftIsStoredOnItsOwnDay() {
        let draft = Bench.record(Bench.today - 1)
        let bench = Bench(storage: FakeStorage(draft: draft)), today = bench.makeToday()
        XCTAssertEqual(bench.storage.records, [Bench.today - 1: draft])
        XCTAssertNil(bench.storage.draft)
        XCTAssertEqual(today.phase, .empty)
    }

    func testMidnightLocksTheUnsavedPour() {
        let bench = Bench(), today = open(bench)
        bench.pour(0, into: today)
        bench.clock.today = Bench.today + 1
        today.refreshDay()
        XCTAssertEqual(Array(bench.storage.records.keys), [Bench.today])
        XCTAssertEqual(today.day, Bench.today + 1)
        XCTAssertEqual(today.phase, .empty)
        XCTAssertEqual(today.mix, [])
        XCTAssertNil(bench.storage.draft)
    }
}
