import OpaliaCore
import XCTest
@testable import Opalia

/// İlk açılış: sorular, birlikte doldurulan küre ve yarıda kalma.
@MainActor
final class OnboardingViewModelTests: XCTestCase {
    private func make(_ bench: Bench) -> (onboarding: OnboardingViewModel, today: TodayViewModel) {
        let today = bench.makeToday()
        return (OnboardingViewModel(store: bench.store, today: today, haptics: bench.haptics), today)
    }

    func testAsksNameAndAgeThenOpensTheShelf() {
        let bench = Bench(), (model, today) = make(bench)
        XCTAssertEqual(model.question, .name)
        XCTAssertFalse(model.canContinue)
        model.next()
        XCTAssertEqual(model.question, .name, "Boş adla ilerlenmez")
        model.name = "  Deniz "
        model.next()
        XCTAssertEqual(model.givenName, "Deniz")
        XCTAssertEqual(model.question, .age)
        model.age = 30
        model.next()
        XCTAssertEqual(bench.store.settings.person.birthYear, 1996)
        XCTAssertEqual(model.question, .ready)
        XCTAssertEqual(today.phase, .empty)
        model.next()
        XCTAssertFalse(model.isAsking)
        XCTAssertEqual(model.step, .pour)
        XCTAssertEqual(today.phase, .pouring)
    }

    func testBothQuestionsCanBeSkipped() {
        let bench = Bench(), (model, _) = make(bench)
        model.skip()
        model.skip()
        XCTAssertEqual(model.question, .ready)
        XCTAssertNil(model.givenName)
        XCTAssertEqual(bench.store.settings.person, Person())
    }

    func testLongNamesAreCut() {
        let (model, _) = make(Bench())
        model.name = String(repeating: "a", count: 40)
        XCTAssertEqual(model.name.count, Person.nameLimit)
    }

    func testNeverShownToSomeoneWithOrbs() {
        let (model, _) = make(Bench(daysAgo: [1]))
        model.resume()
        XCTAssertFalse(model.isAsking)
        XCTAssertFalse(model.isGuiding)
    }

    func testResumesTheFirstOrbAfterARestart() {
        let storage = FakeStorage()
        let (first, _) = make(Bench(storage: storage))
        first.skip()
        first.skip()
        first.next()
        let (second, today) = make(Bench(storage: storage))
        XCTAssertFalse(second.isAsking)
        second.resume()
        XCTAssertEqual(second.step, .pour)
        XCTAssertEqual(today.phase, .pouring)
    }

    func testFollowsTheOrbUntilItIsSaved() {
        let bench = Bench(), (model, today) = make(bench)
        model.skip()
        model.skip()
        model.next()
        bench.pour(0, into: today)
        model.observe()
        XCTAssertEqual(model.step, .blend)
        today.undo()
        bench.run(0.1, today.render)
        model.observe()
        XCTAssertEqual(model.step, .pour, "Geri alınca başa dönmeli")
        bench.pour(0, into: today)
        model.observe()
        model.skipLesson()
        XCTAssertEqual(model.step, .stir)
        today.save(to: CGRect(x: 330, y: 20, width: 34, height: 34))
        model.observe()
        XCTAssertEqual(model.step, .stir, "Küre yerine oturmadan veda edilmez")
        bench.run(2.5, today.render)
        model.observe()
        XCTAssertEqual(model.step, .farewell)
        model.finish()
        XCTAssertFalse(model.isGuiding)
        XCTAssertEqual(bench.store.settings.onboarding, .done)
    }

    func testLeavingThePourEndsTheGuide() {
        let bench = Bench(), (model, today) = make(bench)
        model.skip()
        model.skip()
        model.next()
        model.follow(today.phase)
        XCTAssertTrue(model.isGuiding)
        today.leave()
        model.follow(today.phase)
        XCTAssertFalse(model.isGuiding)
        XCTAssertEqual(bench.store.settings.onboarding, .done)
    }
}
