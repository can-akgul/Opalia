import XCTest
@testable import OpaliaCore

/// İki sıralı döküm rafı ve kayma fiziği.
final class ShelfRowTests: XCTestCase {
    func testEveryEmotionHasARow() {
        let shelf = PotionShelf()
        XCTAssertEqual(shelf.visible(in: .upper).map(\.id), ["joy", "excitement", "hope", "love", "pride", "peace", "focus"])
        XCTAssertEqual(shelf.visible(in: .lower).map(\.id), ["tired", "longing", "sad", "anxiety", "anger"])
    }

    func testPotionsMoveBetweenRows() {
        var shelf = PotionShelf()
        shelf.move("longing", to: .upper)
        XCTAssertEqual(shelf["longing"]?.row, .upper)
        XCTAssertEqual(shelf["longing"]?.isEdited, false, "Yer değiştirmek paleti engellememeli")
        let mine = shelf.add(name: "Gece", color: HexColor(0x445566), row: .lower)
        XCTAssertEqual(shelf.visible(in: .lower).last?.id, mine.id)
    }

    /// Sıra bilgisi olmayan eski kayıtlar okunur, kullanıcının iksirleri kaybolmaz.
    func testReadsShelvesSavedBeforeRows() throws {
        var shelf = PotionShelf()
        shelf.add(name: "Gece", color: HexColor(0x445566), id: "mine")
        let json = try XCTUnwrap(String(data: JSONEncoder().encode(shelf), encoding: .utf8)).replacingOccurrences(of: #","chosenRow":"upper""#, with: "").replacingOccurrences(of: #""chosenRow":"upper","#, with: "")
        XCTAssertFalse(json.contains("chosenRow"))
        let old = try JSONDecoder().decode(PotionShelf.self, from: Data(json.utf8))
        XCTAssertEqual(old["mine"]?.row, .upper)
        XCTAssertEqual(old["sad"]?.row, .lower)
    }

    private func slide() -> ShelfSlide {
        var slide = ShelfSlide()
        slide.configure(count: 7, limit: 234)
        return slide
    }

    private func settle(_ slide: inout ShelfSlide) -> Int {
        for frame in 1...600 {
            slide.advance(by: 1 / 60)
            if slide.isCalm { return frame }
        }
        return .max
    }

    func testBottlesLeanWithTheFlingAndStandUpAgain() {
        var slide = slide()
        slide.grab()
        slide.drag(-60, velocity: -700)
        XCTAssertEqual(slide.offset, 60)
        slide.release(velocity: -700)
        for _ in 0..<8 { slide.advance(by: 1 / 60) }
        XCTAssertTrue(slide.bottles.allSatisfy { $0.angle > 0.03 && $0.angle < 0.4 && $0.slosh > 0 })
        XCTAssertLessThan(settle(&slide), 360, "Raf birkaç saniyede durulmalı")
        XCTAssertGreaterThan(slide.offset, 60)
        XCTAssertLessThanOrEqual(slide.offset, 234)
    }

    func testSpringsBackFromTheEnds() {
        for direction in [1.0, -1] {
            var slide = slide()
            slide.jump(to: direction > 0 ? 0 : 234)
            slide.grab()
            slide.drag(direction * 100, velocity: 0)
            XCTAssertEqual(slide.offset, direction > 0 ? -35 : 269, accuracy: 0.001)
            slide.release(velocity: direction * 2000)
            XCTAssertLessThan(settle(&slide), 600)
            XCTAssertEqual(slide.offset, direction > 0 ? 0 : 234)
        }
    }

    func testStaysPutWhenEverythingFits() {
        var slide = ShelfSlide()
        slide.configure(count: 3, limit: -40)
        slide.grab()
        slide.drag(-50, velocity: -300)
        slide.release(velocity: -300)
        _ = settle(&slide)
        XCTAssertEqual(slide.offset, 0)
    }
}
