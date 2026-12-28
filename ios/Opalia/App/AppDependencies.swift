import Foundation
import OpaliaCore
import UIKit
import WidgetKit

/// Uygulamanın parçalarının birleştiği tek yer. Ekranlar somut türleri değil protokolleri görür.
@MainActor
final class AppDependencies {
    let store: JournalStore
    let sound: SoundPlaying
    let haptics: HapticsPlaying
    let motion: MotionSensing
    let pairing: PairingService
    let reminders: ReminderScheduling
    let toaster = Toaster()
    let router: AppRouter
    let today: TodayViewModel
    let onboarding: OnboardingViewModel
    let recap: RecapViewModel
    let widgets: WidgetPublisher

    init(options: LaunchOptions = LaunchOptions()) {
        let now: () -> Date = { options.demoDay?.date ?? Date() }
        let day = DayKey(date: now())
        if options.usesDemoData || options.startsEmpty {
            var settings = AppSettings()
            settings.onboarding = options.showsOnboarding ? .asking : .done
            let memory = MemoryRepository(records: options.usesDemoData ? Self.sampleRecords(until: options.fillsToday ? day + 1 : day) : [], settings: settings)
            store = JournalStore(journal: memory, settings: memory, photos: memory, now: now)
        } else {
            let files = FileRepository()
            store = JournalStore(journal: files, settings: files, photos: files)
        }
        sound = SoundEngine()
        haptics = Haptics()
        motion = MotionSensor()
        reminders = ReminderScheduler()
        pairing = options.pairing.map { DemoPairing(today: day, isPaired: $0 != .unpaired, partnerHasPoured: $0 == .poured) } ?? UnavailablePairing()
        sound.isEnabled = store.settings.isSoundOn
        router = AppRouter(store: store, toaster: toaster)
        today = TodayViewModel(store: store, sound: sound, haptics: haptics, motion: motion, pairing: pairing, toaster: toaster)
        onboarding = OnboardingViewModel(store: store, today: today, haptics: haptics)
        recap = RecapViewModel(store: store, haptics: haptics)
        // Örnek arşiv de widget'lara yansır; uygulama normal açılınca kullanıcının küreleri geri gelir.
        widgets = WidgetPublisher(store: store, pairing: pairing, file: WidgetBoardFile(),
                                  canDraw: { UIApplication.shared.applicationState != .background },
                                  draw: { await SnapshotStudio.shared.picture($0, pixels: $1) },
                                  reload: { WidgetCenter.shared.reloadAllTimelines() })
        reminders.onOpen = { [store, router] in
            store.refreshToday()
            if store.todayRecord == nil { router.pourToday() } else { router.tab = .today }
        }
    }

    private static func sampleRecords(until day: DayKey) -> [DayRecord] {
        SampleJournal.records(today: day, names: \.name, notes: [
            String(localized: "Sahilde uzun bir yürüyüş yaptık. Rüzgâr bütün günü üstümden aldı."),
            String(localized: "Sunum beklediğimden iyi geçti, akşam kendime çay demledim."),
            String(localized: "Kafam dağınıktı ama eski bir arkadaşım aradı."),
        ])
    }

    // MARK: Ekran modelleri

    func makeCalendar() -> CalendarViewModel { CalendarViewModel(store: store, sound: sound, haptics: haptics) }
    func makeDome() -> DomeViewModel { DomeViewModel(store: store, sound: sound, haptics: haptics, motion: motion) }
    func makeDayPanel(_ day: DayKey) -> DayPanelViewModel { DayPanelViewModel(day: day, store: store, sound: sound, haptics: haptics, toaster: toaster) }
    func makePotionShelf() -> PotionShelfViewModel { PotionShelfViewModel(store: store, sound: sound, haptics: haptics, toaster: toaster) }
    func makePotionEditor(_ id: String?) -> PotionEditorViewModel { PotionEditorViewModel(potionID: id, store: store, toaster: toaster) }
    func makeProfile() -> ProfileViewModel { ProfileViewModel(store: store, sound: sound, haptics: haptics, pairing: pairing, reminders: reminders, toaster: toaster) }
}
