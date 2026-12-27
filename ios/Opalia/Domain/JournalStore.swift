import Observation
import OpaliaCore
import UIKit

/// Uygulamanın tek doğruluk kaynağı: arşiv, iksirler ve tercihler. Her değişiklik hemen kaydedilir.
@MainActor @Observable
final class JournalStore {
    private(set) var journal: Journal
    private(set) var settings: AppSettings
    private(set) var today: DayKey
    /// Doluysa kayıt diske yazılamadı.
    private(set) var hasStorageError = false
    /// Yeni kaydedilmiş ama fanusta henüz görülmemiş küre. Fanus açılınca tepeden düşer.
    @ObservationIgnored var arrival: DayKey?

    @ObservationIgnored private let journalRepository: JournalRepository
    @ObservationIgnored private let settingsRepository: SettingsRepository
    @ObservationIgnored private let photoRepository: PhotoRepository
    @ObservationIgnored private let now: () -> Date

    init(journal: JournalRepository, settings: SettingsRepository, photos: PhotoRepository, now: @escaping () -> Date = Date.init) {
        journalRepository = journal
        settingsRepository = settings
        photoRepository = photos
        self.now = now
        self.journal = Journal(records: journal.loadRecords())
        self.settings = settings.loadSettings()
        today = DayKey(date: now())
    }

    // MARK: Gün

    /// Gece yarısı geçtiyse bugünü yeniler.
    @discardableResult
    func refreshToday() -> Bool {
        let current = DayKey(date: now())
        guard current != today else { return false }
        today = current
        return true
    }

    var todayRecord: DayRecord? { journal[today] }
    var streak: Int { journal.streak(today: today) }
    var bestStreak: Int { journal.bestStreak(today: today) }
    func isUnlocked(_ texture: OrbTexture) -> Bool { bestStreak >= texture.requiredStreak }

    // MARK: Kayıt

    func save(_ record: DayRecord) {
        if settings.lastTexture != record.look.texture { update { $0.lastTexture = record.look.texture } }
        // En son yazılır: `hasStorageError` kürenin kaydını anlatır.
        journal.save(record)
        attempt { try journalRepository.save(record) }
    }

    func delete(_ day: DayKey) {
        journal.delete(day)
        attempt {
            try journalRepository.delete(day)
            try photoRepository.deletePhoto(for: day)
        }
    }

    var draft: DayRecord? {
        get { journalRepository.loadDraft() }
        set { attempt { try journalRepository.saveDraft(newValue) } }
    }

    // MARK: Fotoğraf

    func photo(for day: DayKey) -> UIImage? { photoRepository.photo(for: day) }

    func setPhoto(_ image: UIImage?, for day: DayKey) {
        attempt {
            if let image { try photoRepository.save(image, for: day) } else { try photoRepository.deletePhoto(for: day) }
        }
    }

    // MARK: Tercihler

    var shelf: PotionShelf { settings.shelf }

    func update(_ change: (inout AppSettings) throws -> Void) rethrows {
        var copy = settings
        try change(&copy)
        guard copy != settings else { return }
        settings = copy
        attempt { try settingsRepository.save(copy) }
    }

    private func attempt(_ work: () throws -> Void) {
        do {
            try work()
            hasStorageError = false
        } catch {
            hasStorageError = true
        }
    }
}
