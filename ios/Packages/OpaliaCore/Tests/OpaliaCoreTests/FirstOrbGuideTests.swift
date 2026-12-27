import XCTest
@testable import OpaliaCore

/// İlk küre anlatımı kullanıcının yaptığını izler.
final class FirstOrbGuideTests: XCTestCase {
    private func guide(after moments: FirstOrbGuide.Moment...) -> FirstOrbGuide {
        var guide = FirstOrbGuide()
        for moment in moments { guide.observe(moment) }
        return guide
    }

    func testWalksThroughEveryLesson() {
        var guide = FirstOrbGuide(), seen = [guide.step]
        let moments: [FirstOrbGuide.Moment] = [.init(), .init(colors: 1, isPouring: true), .init(colors: 1), .init(colors: 2, isPouring: true), .init(colors: 2),
                                               .init(colors: 2, strokes: 1), .init(colors: 2, strokes: 3), .init(colors: 2, strokes: 3, isSaved: true)]
        for moment in moments where guide.observe(moment) { seen.append(guide.step) }
        XCTAssertEqual(seen, FirstOrbGuide.Step.allCases)
    }

    func testWaitsForTheBottleToLand() {
        XCTAssertEqual(guide(after: .init(colors: 1, isPouring: true)).step, .pour)
    }

    func testStartsOverWhenTheOrbIsEmptied() {
        XCTAssertEqual(guide(after: .init(colors: 1), .init(colors: 2), .init()).step, .pour)
    }

    func testOneColourIsEnough() {
        var guide = guide(after: .init(colors: 1))
        guide.skip()
        XCTAssertEqual(guide.step, .stir)
        guide.skip()
        XCTAssertEqual(guide.step, .save)
        guide.skip()
        XCTAssertEqual(guide.step, .save, "Kaydetme adımı geçilemez")
    }

    func testSavingEarlyEndsTheLessons() {
        var guide = guide(after: .init(colors: 1), .init(colors: 1, isSaved: true))
        XCTAssertEqual(guide.step, .farewell)
        XCTAssertFalse(guide.observe(.init()), "Vedadan geri dönülmez")
    }
}
