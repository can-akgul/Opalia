import CoreGraphics
import Observation
import OpaliaCore

/// Hangi sekmenin, panelin ve tam ekranın açık olduğu.
@MainActor @Observable
final class AppRouter {
    enum Tab: Hashable { case library, today, profile }
    enum LibraryPage: Hashable { case calendar, dome, potions }

    enum Panel: Identifiable, Hashable {
        case day(DayKey)
        case potion(String?)
        case palettes

        var id: Self { self }
    }

    var tab = Tab.today
    var libraryPage = LibraryPage.calendar
    var panel: Panel?
    /// Açık panelin üst kenarı; küre bu çizginin üstüne çekilir.
    var panelTop: CGFloat?
    var summary: PeriodSummary?
    /// Bugünün rafının açılması istendi; kök ekran yerine getirip kapatır.
    var isPourRequested = false

    @ObservationIgnored private let store: JournalStore
    @ObservationIgnored private let toaster: Toaster

    init(store: JournalStore, toaster: Toaster) {
        self.store = store
        self.toaster = toaster
    }

    func open(_ day: DayKey) {
        if store.journal[day] != nil {
            panel = .day(day)
        } else if day == store.today {
            pourToday()
        } else if day < store.today {
            toaster.show(String(localized: "Bu gün sessiz geçmiş"))
        }
    }

    /// Widget'tan gelinen yer. Küresi olmayan hafta ve ay takvimi açar.
    func open(_ link: AppLink) {
        store.refreshToday()
        panel = nil
        summary = nil
        switch link {
        case .today: if store.todayRecord == nil { pourToday() } else { tab = .today }
        case .week: show(.week(containing: store.today, in: store.journal))
        case .month: show(.month(store.today.monthKey, in: store.journal))
        case .pair: tab = .profile
        }
    }

    private func show(_ period: PeriodSummary?) {
        summary = period
        guard period == nil else { return }
        libraryPage = .calendar
        tab = .library
    }

    func pourToday() {
        panel = nil
        summary = nil
        tab = .today
        isPourRequested = true
    }

    func showPotions() {
        libraryPage = .potions
        tab = .library
    }
}
