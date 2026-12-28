import OpaliaCore
import UIKit
import XCTest
@testable import Opalia

/// Widget'lara giden dosya: ne zaman yazılır, içinde ne vardır, dokununca nereye gidilir.
@MainActor
final class WidgetTests: XCTestCase {
    /// Yazılan tahtaları ve çizilen küreleri tutar.
    private final class Desk: WidgetBoardWriting {
        var isFull = false
        var canDraw = true
        private(set) var boards: [WidgetBoard<Data>] = []
        var drawn: [OrbLook] = []
        var reloads = 0

        func write(_ board: WidgetBoard<Data>) throws {
            if isFull { throw CocoaError(.fileWriteOutOfSpace) }
            boards.append(board)
        }
    }

    private func make(_ bench: Bench, _ desk: Desk) -> WidgetPublisher {
        WidgetPublisher(store: bench.store, pairing: bench.pairing, file: desk, canDraw: { desk.canDraw }, draw: { look, _ in
            desk.drawn.append(look)
            return Data("\(look.seed)".utf8)
        }, reload: { desk.reloads += 1 })
    }

    /// Bekleyen yayınların bitmesi için yeterli süre.
    private func settle() async { try? await Task.sleep(for: .milliseconds(60)) }

    func testPublishesOnceAndFollowsTheStore() async {
        let bench = Bench(daysAgo: [1]), desk = Desk(), widgets = make(bench, desk)
        widgets.refresh()
        await eventually { desk.reloads == 1 }
        XCTAssertNil(desk.boards.last?.today)
        XCTAssertEqual(desk.boards.last?.week?.dayCount, 1)

        widgets.refresh()
        await settle()
        XCTAssertEqual(desk.reloads, 1, "Değişiklik yoksa yeniden yazılmaz")

        bench.store.save(Bench.record())
        await eventually { desk.reloads == 2 }
        XCTAssertNotNil(desk.boards.last?.today)
        bench.store.delete(Bench.today)
        await eventually { desk.reloads == 3 }
        XCTAssertNil(desk.boards.last?.today)
    }

    func testANoteDoesNotWakeTheWidgets() async {
        let bench = Bench(daysAgo: [0]), desk = Desk(), widgets = make(bench, desk)
        widgets.refresh()
        await eventually { desk.reloads == 1 }
        bench.store.save(Bench.record(note: "gizli"))
        await settle()
        XCTAssertEqual(desk.reloads, 1)
    }

    func testOnlyChangedOrbsAreDrawnAgain() async {
        let bench = Bench(daysAgo: [0, 1]), desk = Desk(), widgets = make(bench, desk)
        widgets.refresh()
        await eventually { desk.reloads == 1 }
        desk.drawn = []
        bench.pairing.state = .paired(.init(dayCount: 1, sharedStreak: 0, partnerToday: PartnerPayload(sharing: Bench.record(Bench.today, [(.sad, 1)]))))
        widgets.refresh()
        await eventually { desk.reloads == 2 }
        XCTAssertEqual(desk.drawn.count, 2, "Yalnızca partnerin küresi ve Ortak Küre")
        guard case let .paired(pair) = desk.boards.last?.pairing else { return XCTFail("Eşleşme yazılmadı") }
        XCTAssertNotNil(pair.shared)
    }

    func testWaitsForTheForegroundAndRetriesAfterAnError() async {
        let bench = Bench(daysAgo: [0]), desk = Desk(), widgets = make(bench, desk)
        desk.canDraw = false
        widgets.refresh()
        await settle()
        XCTAssertTrue(desk.drawn.isEmpty)

        desk.canDraw = true
        desk.isFull = true
        widgets.refresh()
        await settle()
        XCTAssertEqual(desk.reloads, 0)

        desk.isFull = false
        widgets.refresh()
        await eventually { desk.reloads == 1 }
    }

    func testRecolouringAPotionReachesTheWidgets() async {
        let bench = Bench(daysAgo: [0]), desk = Desk(), widgets = make(bench, desk), mint = HexColor(0x5FE0C0)
        widgets.refresh()
        await eventually { desk.reloads == 1 }
        bench.store.update { $0.shelf.edit("joy", name: "Keyif", color: mint) }
        await eventually { desk.reloads == 2 }
        XCTAssertEqual(desk.drawn.last?.mix.first?.color, mint)
    }

    /// Kayıt uçuşu bitmeden ana ekrana dönülürse küre yine de öndeyken kaydedilir.
    func testLeavingDuringTheFlightStillSaves() {
        let bench = Bench(), today = bench.makeToday()
        today.startPouring()
        bench.pour(0, into: today)
        today.save(to: CGRect(x: 180, y: 60, width: 40, height: 40))
        XCTAssertNil(bench.store.todayRecord)
        today.resignActive()
        XCTAssertNotNil(bench.store.todayRecord)
    }

    // MARK: Dosya ve çizim

    func testFileRoundTrip() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = WidgetBoardFile(folder: folder), journal = Journal(records: [Bench.record(note: "çok gizli not")])
        XCTAssertNil(file.read())
        let board = await WidgetBoard(journal: journal, day: Bench.today, pairing: .unpaired).map { look, _ in Data("\(look.seed)".utf8) }
        try file.write(board)
        XCTAssertEqual(file.read(), board)
        XCTAssertNil(try Data(contentsOf: file.url).range(of: Data("gizli".utf8)))
    }

    func testPicturesAreDrawnAtTheAskedSize() async throws {
        let studio = SnapshotStudio()
        for look in [Bench.record().look, OrbLook(seed: 0, mix: [])] {
            let data = await studio.picture(look, pixels: 96), image = try XCTUnwrap(UIImage(data: XCTUnwrap(data))?.cgImage)
            XCTAssertEqual(image.width, 96)
            XCTAssertEqual(image.height, 96)
        }
    }

    // MARK: Dokunma

    func testLinksSurviveTheTrip() {
        for link in AppLink.allCases { XCTAssertEqual(AppLink(url: link.url), link) }
        XCTAssertNil(AppLink(url: URL(filePath: "/today")))
        XCTAssertNil(AppLink(url: URL(string: "opalia://elsewhere")!))
    }

    func testWidgetsOpenTheirOwnScreen() {
        let empty = Bench(), start = AppRouter(store: empty.store, toaster: empty.toaster)
        start.open(.today)
        XCTAssertTrue(start.isPourRequested, "Boş gün rafı açar")
        start.open(.week)
        XCTAssertNil(start.summary)
        XCTAssertEqual(start.tab, .library)

        let bench = Bench(daysAgo: [0]), router = AppRouter(store: bench.store, toaster: bench.toaster)
        router.panel = .palettes
        router.open(.week)
        XCTAssertNil(router.panel)
        XCTAssertEqual(router.summary?.kind, .week)
        router.libraryPage = .dome
        router.open(.month)
        XCTAssertNil(router.summary)
        XCTAssertEqual(router.tab, .library)
        XCTAssertEqual(router.libraryPage, .calendar)
        router.open(.pair)
        XCTAssertNil(router.summary)
        XCTAssertEqual(router.tab, .profile)
        router.open(.today)
        XCTAssertEqual(router.tab, .today)
        XCTAssertFalse(router.isPourRequested)
    }
}
