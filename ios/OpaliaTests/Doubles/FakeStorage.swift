import OpaliaCore
import UIKit
@testable import Opalia

/// Bellekte duran depo. Çağrıları sırasıyla yazar; `isFull` açıkken yazma hata verir, silme gerçek diskteki gibi çalışır.
final class FakeStorage: JournalRepository, SettingsRepository, PhotoRepository {
    enum Call: Equatable {
        case saveDay(DayKey), deleteDay(DayKey), saveDraft(DayKey?), saveSettings, savePhoto(DayKey), deletePhoto(DayKey)

        var isRemoval: Bool {
            switch self {
            case .deleteDay, .deletePhoto, .saveDraft(nil): true
            default: false
            }
        }
    }

    var isFull = false
    private(set) var calls: [Call] = []
    private(set) var records: [DayKey: DayRecord]
    private(set) var draft: DayRecord?
    private(set) var settings: AppSettings
    private(set) var photos: [DayKey: UIImage] = [:]

    init(records: [DayRecord] = [], draft: DayRecord? = nil, settings: AppSettings = AppSettings()) {
        self.records = Dictionary(uniqueKeysWithValues: records.map { ($0.day, $0) })
        self.draft = draft
        self.settings = settings
    }

    private func write(_ call: Call, _ change: () -> Void) throws {
        calls.append(call)
        if isFull, !call.isRemoval { throw CocoaError(.fileWriteOutOfSpace) }
        change()
    }

    func loadRecords() -> [DayRecord] { Array(records.values) }
    func save(_ record: DayRecord) throws { try write(.saveDay(record.day)) { records[record.day] = record } }
    func delete(_ day: DayKey) throws { try write(.deleteDay(day)) { records[day] = nil } }
    func loadDraft() -> DayRecord? { draft }
    func saveDraft(_ draft: DayRecord?) throws { try write(.saveDraft(draft?.day)) { self.draft = draft } }

    func loadSettings() -> AppSettings { settings }
    func save(_ settings: AppSettings) throws { try write(.saveSettings) { self.settings = settings } }

    func photo(for day: DayKey) -> UIImage? { photos[day] }
    func save(_ image: UIImage, for day: DayKey) throws { try write(.savePhoto(day)) { photos[day] = image } }
    func deletePhoto(for day: DayKey) throws { try write(.deletePhoto(day)) { photos[day] = nil } }
}
