import OpaliaCore
import XCTest
@testable import Opalia

@MainActor
final class PotionTests: XCTestCase {
    func testPaletteIsStoredAndKeepsEditedPotions() {
        let bench = Bench(), mine = HexColor(0x5FE0C0)
        bench.store.update { $0.shelf.edit("joy", name: nil, color: mine) }
        let shelf = bench.makePotions(), theme = PaletteTheme.allCases.first { $0 != shelf.theme }!
        let before = shelf.potions
        shelf.apply(theme)
        XCTAssertEqual(bench.storage.settings.shelf.theme, theme)
        XCTAssertEqual(bench.store.shelf["joy"]?.color, mine)
        XCTAssertNotEqual(shelf.potions, before)
    }

    func testRestoringDefaultsKeepsOwnPotions() {
        let bench = Bench()
        bench.store.update {
            $0.shelf.add(name: "Telaş", color: HexColor(0x5FE0C0), id: "own")
            $0.shelf.edit("joy", name: "Keyif", color: HexColor(0x5FE0C0))
        }
        bench.makePotions().restoreDefaults()
        XCTAssertNil(bench.store.shelf["joy"]?.customName)
        XCTAssertNotNil(bench.store.shelf["own"])
    }

    func testCreatingAPotion() {
        let bench = Bench(), editor = bench.makeEditor(nil), count = bench.store.shelf.potions.count
        XCTAssertFalse(editor.canSave)
        editor.name = "   "
        XCTAssertFalse(editor.canSave)
        editor.name = "  Çok uzun bir duygu adı"
        XCTAssertEqual(editor.name.count, 14)
        editor.name = " Telaş "
        editor.pick(hue: 2, saturation: 0.8)
        editor.save()
        XCTAssertEqual(bench.storage.settings.shelf.potions.count, count + 1)
        XCTAssertEqual(bench.storage.settings.shelf.potions.last?.customName, "Telaş")
        XCTAssertEqual(bench.storage.settings.shelf.potions.last?.color, editor.color)
    }

    /// Renge dokunmadan kaydetmek, dönüşüm hatası yüzünden rengi kaydırmaz.
    func testSavingWithoutChangesKeepsThePotion() throws {
        let bench = Bench(), before = try XCTUnwrap(bench.store.shelf["love"])
        bench.makeEditor("love").save()
        XCTAssertEqual(bench.store.shelf["love"], before)
    }

    func testToneChangesTheColour() throws {
        let bench = Bench(), editor = bench.makeEditor("love"), before = editor.color
        editor.pick(PotionEditorViewModel.Tone.allCases.first { $0 != editor.tone }!)
        XCTAssertNotEqual(editor.color, before)
        editor.save()
        XCTAssertEqual(bench.store.shelf["love"]?.isEdited, true)
    }

    func testLookalikeWarning() throws {
        let bench = Bench(), editor = bench.makeEditor("love")
        XCTAssertNil(editor.warning)
        bench.store.update { $0.shelf.edit("joy", name: nil, color: editor.color) }
        XCTAssertNotNil(editor.warning)
    }

    func testShelfNeverDropsBelowTwo() {
        let bench = Bench(), ids = bench.store.shelf.visible.map(\.id)
        let hidden = ids.map { bench.makeEditor($0).toggleVisibility() }
        XCTAssertEqual(hidden.filter { !$0 }.count, 2)
        XCTAssertEqual(bench.store.shelf.visible.map(\.id), Array(ids.suffix(2)))
        XCTAssertTrue(bench.makeEditor(ids[0]).toggleVisibility())
        XCTAssertEqual(bench.store.shelf.visible.count, 3)
        XCTAssertFalse(bench.makeEditor(nil).toggleVisibility())
    }
}
