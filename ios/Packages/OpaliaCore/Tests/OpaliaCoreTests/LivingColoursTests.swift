import XCTest
@testable import OpaliaCore

/// İksirin rengi değişince eski küreler de değişir.
final class LivingColoursTests: XCTestCase {
    private let mint = HexColor(0x5FE0C0)

    private func name(_ potion: Potion) -> String { potion.customName ?? potion.id }

    func testPastOrbsTakeTheNewColourAndName() {
        var shelf = PotionShelf(), journal = Journal(records: [Fixture.record(Fixture.today - 40, [(.joy, 0.7), (.sad, 0.3)])])
        let before = journal.all[0]
        shelf.edit("joy", name: "Keyif", color: mint)
        journal.follow(shelf.faces(name: name))
        let after = journal.all[0]
        XCTAssertEqual(after.look.mix.map(\.color), [mint, before.look.mix[1].color])
        XCTAssertEqual(after.look.mix.map(\.name), ["Keyif", "sad"])
        XCTAssertEqual(after.look.mix.map(\.ratio), [0.7, 0.3])
        XCTAssertEqual(after.look.seed, before.look.seed)
        XCTAssertEqual(journal.monthSummary((Fixture.today - 40).monthKey)?.look.mix.first?.color, mint)
    }

    func testGoingBackToTheOldPaletteRestoresTheOrb() {
        var shelf = PotionShelf()
        let look = Fixture.record().look, original = look.following(shelf.faces(name: name))
        shelf.apply(.pastel)
        XCTAssertNotEqual(look.following(shelf.faces(name: name)), original)
        shelf.apply(.cosmic)
        XCTAssertEqual(look.following(shelf.faces(name: name)), original)
    }

    func testHiddenPotionsStillColourTheirOrbs() throws {
        var shelf = PotionShelf()
        shelf.edit("joy", name: nil, color: mint)
        try shelf.setHidden(true, for: "joy")
        XCTAssertEqual(Fixture.record().look.following(shelf.faces(name: name)).mix.map(\.color), [mint])
    }

    /// Gün içinde rengi değişmiş iksir, aynı kürede iki kez durmaz.
    func testTwoColoursOfOnePotionBecomeOne() {
        var look = Fixture.record(Fixture.today, [(.joy, 0.5), (.sad, 0.2)]).look
        look.mix.append(ColorShare(potionID: "joy", name: "joy", color: mint, ratio: 0.3))
        let mix = look.following(PotionShelf().faces(name: name)).mix
        XCTAssertEqual(mix.map(\.potionID), ["joy", "sad"])
        XCTAssertEqual(mix.percents, [80, 20])
    }

    func testUnknownColoursStayAsTheyAre() {
        let look = OrbLook(seed: 1, mix: [ColorShare(potionID: "partner-0", name: "", color: mint, ratio: 1)])
        XCTAssertEqual(look.following(PotionShelf().faces(name: name)), look)
    }

    func testOnlyColoursAndNamesChangeTheFaces() throws {
        let shelf = PotionShelf()
        var other = shelf
        try other.setHidden(true, for: "joy")
        other.move("sad", to: .upper)
        XCTAssertEqual(shelf.faces(), other.faces())
        other.edit("sad", name: "Hüzün", color: other["sad"]!.color)
        XCTAssertNotEqual(shelf.faces(), other.faces())
    }
}
