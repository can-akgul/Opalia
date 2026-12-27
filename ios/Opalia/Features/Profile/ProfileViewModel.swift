import Observation
import OpaliaCore
import SwiftUI

/// Seri, dokular, eşleşme ve ayarlar.
@MainActor @Observable
final class ProfileViewModel {
    private(set) var hasSentLight = false

    @ObservationIgnored private let store: JournalStore
    @ObservationIgnored private let sound: SoundPlaying
    @ObservationIgnored private let haptics: HapticsPlaying
    @ObservationIgnored private let pairing: PairingService
    @ObservationIgnored private let reminders: ReminderScheduling
    @ObservationIgnored private let toaster: Toaster

    init(store: JournalStore, sound: SoundPlaying, haptics: HapticsPlaying, pairing: PairingService, reminders: ReminderScheduling, toaster: Toaster) {
        self.store = store
        self.sound = sound
        self.haptics = haptics
        self.pairing = pairing
        self.reminders = reminders
        self.toaster = toaster
    }

    // MARK: Özet

    var monthLook: OrbLook? { store.journal.monthSummary(store.today.monthKey)?.look }
    var streak: Int { store.streak }
    var orbCount: Int { store.journal.count }
    func isUnlocked(_ texture: OrbTexture) -> Bool { store.isUnlocked(texture) }

    var nextTexture: (texture: OrbTexture, daysLeft: Int, progress: Double)? {
        guard let next = OrbTexture.allCases.first(where: { !store.isUnlocked($0) }) else { return nil }
        return (next, max(1, next.requiredStreak - streak), min(1, Double(streak) / Double(next.requiredStreak)))
    }

    /// Doku önizlemeleri son kürenin renkleriyle gösterilir.
    func preview(_ texture: OrbTexture) -> OrbLook? {
        guard var look = store.journal.all.last?.look else { return nil }
        look.texture = texture
        return look
    }

    // MARK: Eşleşme

    var pairingState: PairingState { pairing.state }
    var todayRecord: DayRecord? { store.todayRecord }

    func sendLight() {
        hasSentLight = true
        sound.play(.chime)
        haptics.success()
        Task { await pairing.sendLight() }
    }

    func join(code: String) {
        Task {
            if await pairing.join(code: code) {
                sound.play(.chime)
                haptics.success()
            } else {
                toaster.show(String(localized: "Bu kod bulunamadı"))
            }
        }
    }

    // MARK: Ayarlar

    var name: String {
        get { store.settings.person.name }
        set { store.update { $0.person.name = String(newValue.prefix(Person.nameLimit)) } }
    }

    var isSoundOn: Bool {
        get { store.settings.isSoundOn }
        set {
            store.update { $0.isSoundOn = newValue }
            sound.isEnabled = newValue
        }
    }

    var isReminderOn: Bool {
        get { store.settings.reminderMinute != nil }
        set { newValue ? schedule(21 * 60) : cancelReminder() }
    }

    var reminderTime: Date {
        get {
            let minute = store.settings.reminderMinute ?? 21 * 60
            return Calendar.current.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: .now) ?? .now
        }
        set {
            let parts = Calendar.current.dateComponents([.hour, .minute], from: newValue)
            schedule((parts.hour ?? 21) * 60 + (parts.minute ?? 0))
        }
    }

    private func schedule(_ minute: Int) {
        store.update { $0.reminderMinute = minute }
        Task {
            let isAllowed = await reminders.schedule(minute: minute)
            // İzin beklenirken hatırlatma kapatıldıysa kurulanı geri al.
            if store.settings.reminderMinute == nil { return reminders.cancel() }
            if !isAllowed {
                store.update { $0.reminderMinute = nil }
                toaster.show(String(localized: "Bildirim izni kapalı. iPhone Ayarlar'dan açabilirsin."))
            }
        }
    }

    private func cancelReminder() {
        store.update { $0.reminderMinute = nil }
        reminders.cancel()
    }
}
