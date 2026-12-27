import OpaliaCore
import XCTest
@testable import Opalia

@MainActor
final class AppTests: XCTestCase {
    // MARK: Yönlendirme

    func testRouterOpensTheRightPlace() {
        let bench = Bench(daysAgo: [1]), router = AppRouter(store: bench.store, toaster: bench.toaster)
        router.open(Bench.today - 1)
        XCTAssertEqual(router.panel, .day(Bench.today - 1))

        router.panel = nil
        router.open(Bench.today + 1)
        XCTAssertNil(router.panel)
        XCTAssertNil(bench.toaster.message, "Gelecek günler sessizdir")
        router.open(Bench.today - 5)
        XCTAssertNil(router.panel)
        XCTAssertNotNil(bench.toaster.message)

        router.tab = .library
        router.open(Bench.today)
        XCTAssertEqual(router.tab, .today)
        XCTAssertTrue(router.isPourRequested)

        router.showPotions()
        XCTAssertEqual(router.tab, .library)
        XCTAssertEqual(router.libraryPage, .potions)
    }

    func testReminderOpensTheShelfOnlyOnAnEmptyDay() {
        let empty = AppDependencies(options: LaunchOptions(arguments: ["-empty"]))
        empty.router.tab = .profile
        empty.reminders.onOpen()
        XCTAssertEqual(empty.router.tab, .today)
        XCTAssertTrue(empty.router.isPourRequested)

        let full = AppDependencies(options: LaunchOptions(arguments: ["-demo", "-demoToday"]))
        full.router.tab = .profile
        full.reminders.onOpen()
        XCTAssertEqual(full.router.tab, .today)
        XCTAssertFalse(full.router.isPourRequested)
    }

    func testLaunchOptions() {
        let plain = LaunchOptions(arguments: ["Opalia"])
        XCTAssertFalse(plain.usesDemoData || plain.fillsToday || plain.startsEmpty || plain.hostsTests)
        XCTAssertNil(plain.pairing)
        let demo = LaunchOptions(arguments: ["Opalia", "-demo", "-demoToday", "-demoPairing", "waiting"])
        XCTAssertTrue(demo.usesDemoData && demo.fillsToday)
        XCTAssertEqual(demo.pairing, .waiting)
        XCTAssertNil(LaunchOptions(arguments: ["-demoPairing"]).pairing)
        XCTAssertNil(LaunchOptions(arguments: ["-demoPairing", "nobody"]).pairing)
    }

    // MARK: Yerleşim

    func testOrbStaysOnTheStage() {
        XCTAssertEqual(StageLayout().orb, StageLayout.Orb())
        for (width, height) in [(375.0, 420.0), (393, 560), (430, 640)] {
            for isResting in [false, true] {
                let area = CGRect(x: 0, y: 130, width: width, height: height)
                let orb = StageLayout(area: area, isResting: isResting).orb
                let frame = CGRect(x: orb.center.x - orb.radius, y: orb.center.y - orb.radius, width: orb.radius * 2, height: orb.radius * 2)
                XCTAssertTrue(area.contains(frame), "\(width)×\(height), \(isResting)")
                XCTAssertGreaterThan(orb.radius, 80)
            }
        }
    }

    func testOrbMovesAboveThePanel() {
        let area = CGRect(x: 0, y: 130, width: 393, height: 560)
        let orb = StageLayout(area: area, isResting: true, panelTop: 420).orb
        XCTAssertLessThan(orb.center.y + orb.radius, 420)
        XCTAssertGreaterThan(orb.center.y - orb.radius, area.minY)
    }
}
