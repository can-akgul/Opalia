import OpaliaCore
import UIKit

/// Günlük kayıtlarının saklandığı yer. Ekranlar bunun dosya mı iCloud mu olduğunu bilmez.
protocol JournalRepository {
    func loadRecords() -> [DayRecord]
    func save(_ record: DayRecord) throws
    func delete(_ day: DayKey) throws
    /// Yarım kalan döküm; uygulama kapanırsa kaybolmaz.
    func loadDraft() -> DayRecord?
    func saveDraft(_ draft: DayRecord?) throws
}

protocol SettingsRepository {
    func loadSettings() -> AppSettings
    func save(_ settings: AppSettings) throws
}

protocol PhotoRepository {
    func photo(for day: DayKey) -> UIImage?
    func save(_ image: UIImage, for day: DayKey) throws
    func deletePhoto(for day: DayKey) throws
}

enum DomeScope: String, Codable, CaseIterable { case month, year, all }

/// Kullanıcının kendisi hakkında söyledikleri. Cihazdan çıkmaz, eşleşilen partnere de gitmez.
struct Person: Codable, Equatable {
    static let nameLimit = 16

    var name = ""
    /// Yaş her yıl değişir, doğum yılı değişmez.
    var birthYear: Int?
}

/// İlk açılışın neresinde kalındığı.
enum OnboardingStage: String, Codable { case asking, pouring, done }

struct AppSettings: Codable, Equatable {
    var shelf = PotionShelf()
    var lastTexture = OrbTexture.glass
    var domeScope = DomeScope.year
    var isSoundOn = true
    /// Günlük hatırlatma, gece yarısından itibaren dakika. Kapalıysa `nil`.
    var reminderMinute: Int?
    var hasSeenShelfTip = false
    /// Açılmış ya da kapatılmış ay ve yıl önerileri.
    var seenRecaps: Set<String> = []
    var person = Person()
    var onboarding = OnboardingStage.asking

    init() {}

    /// Eksik alanlar varsayılana döner; yeni sürümde eklenen bir tercih eski kaydı bozmaz.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        func read<Value: Decodable>(_ key: CodingKeys, _ fallback: Value) -> Value { (try? values.decodeIfPresent(Value.self, forKey: key)) ?? fallback }
        shelf = read(.shelf, shelf)
        lastTexture = read(.lastTexture, lastTexture)
        domeScope = read(.domeScope, domeScope)
        isSoundOn = read(.isSoundOn, isSoundOn)
        reminderMinute = try? values.decodeIfPresent(Int.self, forKey: .reminderMinute)
        hasSeenShelfTip = read(.hasSeenShelfTip, hasSeenShelfTip)
        seenRecaps = read(.seenRecaps, seenRecaps)
        person = read(.person, person)
        onboarding = read(.onboarding, onboarding)
    }
}

/// Her gün ayrı bir JSON dosyasıdır: bir dosya bozulursa yalnızca o gün etkilenir.
/// Dosyalar cihaz kilitliyken okunamaz ve cihazdan çıkmaz.
final class FileRepository: JournalRepository, SettingsRepository, PhotoRepository {
    private let root: URL
    private let files = FileManager.default
    private let encoder = JSONEncoder(), decoder = JSONDecoder()

    init(root: URL) {
        self.root = root
        encoder.outputFormatting = .sortedKeys
        for folder in ["days", "photos"] {
            try? files.createDirectory(at: root.appending(path: folder), withIntermediateDirectories: true)
        }
        // iCloud yedekleme seçeneği gelene kadar arşiv yalnızca bu cihazdadır.
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        var url = root
        try? url.setResourceValues(values)
    }

    convenience init() { self.init(root: URL.applicationSupportDirectory.appending(path: "Opalia")) }

    private func dayURL(_ day: DayKey) -> URL { root.appending(path: "days/\(day).json") }
    private func photoURL(_ day: DayKey) -> URL { root.appending(path: "photos/\(day).jpg") }
    private var draftURL: URL { root.appending(path: "draft.json") }
    private var settingsURL: URL { root.appending(path: "settings.json") }

    private func write(_ value: some Encodable, to url: URL) throws {
        try encoder.encode(value).write(to: url, options: [.atomic, .completeFileProtectionUnlessOpen])
    }

    private func read<Value: Decodable>(_ type: Value.Type, from url: URL) -> Value? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? decoder.decode(type, from: data)
    }

    private func remove(_ url: URL) throws {
        if files.fileExists(atPath: url.path) { try files.removeItem(at: url) }
    }

    func loadRecords() -> [DayRecord] {
        let urls = (try? files.contentsOfDirectory(at: root.appending(path: "days"), includingPropertiesForKeys: nil)) ?? []
        return urls.compactMap { read(DayRecord.self, from: $0) }
    }

    func save(_ record: DayRecord) throws { try write(record, to: dayURL(record.day)) }
    func delete(_ day: DayKey) throws { try remove(dayURL(day)) }

    func loadDraft() -> DayRecord? { read(DayRecord.self, from: draftURL) }
    func saveDraft(_ draft: DayRecord?) throws {
        if let draft { try write(draft, to: draftURL) } else { try remove(draftURL) }
    }

    func loadSettings() -> AppSettings { read(AppSettings.self, from: settingsURL) ?? AppSettings() }
    func save(_ settings: AppSettings) throws { try write(settings, to: settingsURL) }

    func photo(for day: DayKey) -> UIImage? { UIImage(contentsOfFile: photoURL(day).path) }
    func save(_ image: UIImage, for day: DayKey) throws {
        guard let data = image.jpegData(compressionQuality: 0.85) else { throw CocoaError(.fileWriteUnknown) }
        try data.write(to: photoURL(day), options: [.atomic, .completeFileProtectionUnlessOpen])
    }
    func deletePhoto(for day: DayKey) throws { try remove(photoURL(day)) }
}

/// Tanıtım ve testler için: hiçbir şey diske yazılmaz.
final class MemoryRepository: JournalRepository, SettingsRepository, PhotoRepository {
    private var records: [DayKey: DayRecord]
    private var draft: DayRecord?
    private var settings: AppSettings
    private var photos: [DayKey: UIImage] = [:]

    init(records: [DayRecord] = [], settings: AppSettings = AppSettings()) {
        self.records = Dictionary(uniqueKeysWithValues: records.map { ($0.day, $0) })
        self.settings = settings
    }

    func loadRecords() -> [DayRecord] { Array(records.values) }
    func save(_ record: DayRecord) { records[record.day] = record }
    func delete(_ day: DayKey) { records[day] = nil }
    func loadDraft() -> DayRecord? { draft }
    func saveDraft(_ draft: DayRecord?) { self.draft = draft }
    func loadSettings() -> AppSettings { settings }
    func save(_ settings: AppSettings) { self.settings = settings }
    func photo(for day: DayKey) -> UIImage? { photos[day] }
    func save(_ image: UIImage, for day: DayKey) { photos[day] = image }
    func deletePhoto(for day: DayKey) { photos[day] = nil }
}
