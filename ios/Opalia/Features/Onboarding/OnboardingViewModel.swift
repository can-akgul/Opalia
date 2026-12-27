import Observation
import OpaliaCore
import SwiftUI

/// İlk açılış: ad ve yaş sorulur, sonra ilk küre gerçek ekranda birlikte doldurulur.
/// Yarıda kapanırsa kaldığı yerden sürer, bitince bir daha açılmaz.
@MainActor @Observable
final class OnboardingViewModel {
    enum Question: Hashable { case name, age, ready }

    nonisolated static let ages = 7...99

    private(set) var question: Question?
    private(set) var guide: FirstOrbGuide?
    var name = "" { didSet { if name.count > Person.nameLimit { name = String(name.prefix(Person.nameLimit)) } } }
    var age = 25 { didSet { if age != oldValue { haptics.tap(0.35) } } }

    @ObservationIgnored private let store: JournalStore
    @ObservationIgnored private let today: TodayViewModel
    @ObservationIgnored private let haptics: HapticsPlaying

    init(store: JournalStore, today: TodayViewModel, haptics: HapticsPlaying) {
        self.store = store
        self.today = today
        self.haptics = haptics
        if store.settings.onboarding == .asking, store.journal.isEmpty { question = .name }
    }

    var isAsking: Bool { question != nil }
    var isGuiding: Bool { guide != nil }
    var step: FirstOrbGuide.Step? { guide?.step }
    /// Verilmediyse `nil`.
    var givenName: String? { store.settings.person.name.isEmpty ? nil : store.settings.person.name }

    /// Sorular bitmiş ama ilk küre kaydedilmeden kapanmışsa anlatım yeniden başlar.
    func resume() {
        if !isAsking, !isGuiding, store.settings.onboarding == .pouring, store.journal.isEmpty { beginGuide() }
    }

    // MARK: Sorular

    var canContinue: Bool { question != .name || !trimmedName.isEmpty }
    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    func next() {
        guard canContinue else { return }
        switch question {
        case .name: answer(then: .age) { $0.name = trimmedName }
        case .age: answer(then: .ready) { $0.birthYear = store.today.year - age }
        case .ready:
            store.update { $0.onboarding = .pouring }
            beginGuide()
        case nil: break
        }
    }

    func skip() {
        switch question {
        case .name:
            store.update { $0.person.name = "" }
            ask(.age)
        case .age:
            store.update { $0.person.birthYear = nil }
            ask(.ready)
        case .ready, nil: break
        }
    }

    private func answer(then next: Question, _ change: (inout Person) -> Void) {
        store.update { change(&$0.person) }
        today.celebrate()
        ask(next)
    }

    private func ask(_ next: Question) { withAnimation(.spring(duration: 0.5)) { question = next } }

    // MARK: Birlikte doldurma

    private func beginGuide() {
        withAnimation(.spring(duration: 0.5)) {
            question = nil
            guide = FirstOrbGuide()
        }
        today.startPouring()
    }

    var moment: FirstOrbGuide.Moment {
        FirstOrbGuide.Moment(colors: today.mix.count, isPouring: today.airbornePotion != nil, strokes: today.strokes, isSaved: store.todayRecord != nil)
    }

    func observe() {
        guard var next = guide, next.observe(moment) else { return }
        haptics.tap(0.5)
        withAnimation(.spring(duration: 0.45)) { guide = next }
    }

    func skipLesson() {
        guard var next = guide else { return }
        next.skip()
        withAnimation(.spring(duration: 0.45)) { guide = next }
    }

    /// Dökümden vazgeçmek anlatımı da bitirir.
    func follow(_ phase: TodayViewModel.Phase) { if phase == .empty { finish() } }

    func finish() {
        guard isGuiding else { return }
        withAnimation(.spring(duration: 0.4)) { guide = nil }
        store.update { $0.onboarding = .done }
    }
}
