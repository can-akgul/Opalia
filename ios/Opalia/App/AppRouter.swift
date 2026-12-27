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
