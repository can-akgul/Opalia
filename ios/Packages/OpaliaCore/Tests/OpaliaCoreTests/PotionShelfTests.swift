import XCTest
@testable import OpaliaCore

final class PotionShelfTests: XCTestCase {
    func testStartsWithEveryEmotion() {
        let shelf = PotionShelf()
        XCTAssertEqual(shelf.visible.map(\.id), Emotion.allCases.map(\.rawValue))
        XCTAssertFalse(shelf.isFull)
        XCTAssertEqual(Set(shelf.potions.map(\.shape)).count, BottleShape.allCases.count, "Şişe silueti renk körlüğünde ikinci işarettir")
    }

    func testLastTwoPotionsCannotBeHidden() throws {
        var shelf = PotionShelf()
        for emotion in Emotion.allCases.dropLast(2) { try shelf.setHidden(true, for: emotion.rawValue) }
        XCTAssertThrowsError(try shelf.setHidden(true, for: "anger")) { XCTAssertEqual($0 as? PotionShelf.VisibilityError, .tooFew) }
        XCTAssertEqual(shelf.visible.count, PotionShelf.minimum)
    }

    func testUnknownPotionIsIgnored() throws {
        var shelf = PotionShelf()
        let before = shelf
        shelf.edit("yok", name: "a", color: HexColor(0))
        try shelf.setHidden(true, for: "yok")
        try shelf.setHidden(false, for: "joy")
        XCTAssertEqual(shelf, before)
    }

    func testSavingWithoutChangesKeepsPaletteControl() {
        var shelf = PotionShelf()
        shelf.edit("joy", name: nil, color: Emotion.joy.color)
        shelf.apply(.pastel)
        XCTAssertNotEqual(shelf["joy"]?.color, Emotion.joy.color)
        shelf.apply(.cosmic)
        XCTAssertEqual(shelf, PotionShelf(), "Palet geri alınabilmeli")
    }

    func testRestoringKeepsOwnPotions() {
        var shelf = PotionShelf()
        for name in ["A", "B", "C"] { shelf.add(name: name, color: HexColor(0x44AAFF), id: name) }
        shelf.edit("joy", name: "Kahkaha", color: HexColor(0x123456))
        shelf.restoreDefaults()
        XCTAssertEqual(shelf["joy"]?.color, Emotion.joy.color)
        XCTAssertNotNil(shelf["C"])
        XCTAssertLessThanOrEqual(shelf.visible.count, PotionShelf.capacity)
    }

    func testDarkCustomColorIsLifted() {
        var shelf = PotionShelf()
        XCTAssertEqual(shelf.add(name: "Gece", color: HexColor(0x000000)).color, HexColor(0x000000).legible)
    }

    func testLookalikeWarnsOnlyForCloseVisibleColors() throws {
        var shelf = PotionShelf()
        XCTAssertEqual(shelf.lookalike(of: HexColor(0xFFCF3C), excluding: nil)?.id, "joy")
        XCTAssertNil(shelf.lookalike(of: HexColor(0xFFCF3C), excluding: "joy"), "İksir kendisiyle karşılaştırılmaz")
        try shelf.setHidden(true, for: "joy")
        XCTAssertNil(shelf.lookalike(of: HexColor(0xFFCF3C), excluding: nil))
    }

    func testRoundTrip() throws {
        var shelf = PotionShelf()
        shelf.add(name: "Tatlı Telaş", color: HexColor(0x44AAFF))
        shelf.apply(.aurora)
        XCTAssertEqual(try JSONDecoder().decode(PotionShelf.self, from: JSONEncoder().encode(shelf)), shelf)
    }
}
