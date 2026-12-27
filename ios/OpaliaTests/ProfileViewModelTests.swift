import OpaliaCore
import XCTest
@testable import Opalia

@MainActor
final class ProfileViewModelTests: XCTestCase {
    // MARK: Hatırlatma

    func testReminderIsScheduledForNineInTheEvening() async {
        let bench = Bench(), profile = bench.makeProfile()
        profile.isReminderOn = true
        await eventually { bench.reminders.pending == 21 * 60 }
        XCTAssertEqual(bench.storage.settings.reminderMinute, 21 * 60)
        profile.reminderTime = Calendar.current.date(bySettingHour: 8, minute: 30, second: 0, of: .now)!
        await eventually { bench.reminders.pending == 8 * 60 + 30 }
        profile.isReminderOn = false
        XCTAssertNil(bench.reminders.pending)
        XCTAssertNil(bench.storage.settings.reminderMinute)
    }

    func testDeniedPermissionTurnsTheSwitchBack() async {
        let bench = Bench(), profile = bench.makeProfile()
        bench.reminders.isAllowed = false
        profile.isReminderOn = true
        await eventually { !profile.isReminderOn }
        XCTAssertNil(bench.storage.settings.reminderMinute)
        XCTAssertNotNil(bench.toaster.message)
    }

    func testTurningOffWhileAskingLeavesNoReminder() async {
        let bench = Bench(), profile = bench.makeProfile()
        profile.isReminderOn = true
        profile.isReminderOn = false
        await eventually { bench.reminders.requests.count == 1 }
        await eventually("Kapatılan hatırlatma sonradan kurulmaz") { bench.reminders.pending == nil }
        XCTAssertFalse(profile.isReminderOn)
    }

    // MARK: Eşleşme

    func testJoining() async {
        let bench = Bench(), profile = bench.makeProfile()
        profile.join(code: "YANLIŞ")
        await eventually { bench.toaster.message != nil }
        XCTAssertEqual(bench.haptics.successes, 0)
        profile.join(code: PairingMock.validCode)
        await eventually { bench.haptics.successes == 1 }
        guard case .paired = profile.pairingState else { return XCTFail("Eşleşmedi") }
    }

    func testSendingLight() async {
        let bench = Bench(), profile = bench.makeProfile()
        profile.sendLight()
        XCTAssertTrue(profile.hasSentLight)
        await eventually { bench.pairing.lightCount == 1 }
    }

    // MARK: Özet

    func testSoundSwitch() {
        let bench = Bench(), profile = bench.makeProfile()
        profile.isSoundOn = false
        XCTAssertFalse(bench.sound.isEnabled)
        XCTAssertFalse(bench.storage.settings.isSoundOn)
    }

    func testNextTextureCountsDown() {
        let fresh = Bench().makeProfile().nextTexture
        XCTAssertEqual(fresh?.texture, .frost)
        XCTAssertEqual(fresh?.daysLeft, 7)
        let week = Bench(daysAgo: 0..<10).makeProfile().nextTexture
        XCTAssertEqual(week?.texture, .gold)
        XCTAssertEqual(week?.daysLeft, 20)
        XCTAssertNil(Bench(daysAgo: 0..<30).makeProfile().nextTexture)
    }

    func testPreviewUsesTheLatestColours() {
        XCTAssertNil(Bench().makeProfile().preview(.gold))
        let bench = Bench([Bench.record(Bench.today - 1), Bench.record(Bench.today, [(.love, 1)])])
        let look = bench.makeProfile().preview(.gold)
        XCTAssertEqual(look?.mix.map(\.potionID), ["love"])
        XCTAssertEqual(look?.texture, .gold)
        XCTAssertEqual(bench.makeProfile().orbCount, 2)
    }
}
