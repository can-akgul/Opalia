import Observation
import OpaliaCore
import PhotosUI
import SwiftUI

/// Bir günün paneli. Önce salt okunur açılır; yalnızca bugün, kalem simgesiyle düzenlenebilir.
@MainActor @Observable
final class DayPanelViewModel {
    enum Mode: Equatable { case reading, editing, texture, music, confirmingDelete }

    let day: DayKey
    private(set) var mode = Mode.reading
    private(set) var photo: UIImage?
    var note: String { didSet { if note != oldValue { change { $0.note = note } } } }
    var link: String { didSet { if link != oldValue { setLink() } } }

    @ObservationIgnored private let store: JournalStore
    @ObservationIgnored private let sound: SoundPlaying
    @ObservationIgnored private let haptics: HapticsPlaying
    @ObservationIgnored private let toaster: Toaster

    init(day: DayKey, store: JournalStore, sound: SoundPlaying, haptics: HapticsPlaying, toaster: Toaster) {
        self.day = day
        self.store = store
        self.sound = sound
        self.haptics = haptics
        self.toaster = toaster
        let record = store.journal[day]
        note = record?.note ?? ""
        if case let .link(url) = record?.music { link = url } else { link = "" }
        photo = record?.hasPhoto == true ? store.photo(for: day) : nil
    }

    var record: DayRecord? { store.journal[day] }
    var isToday: Bool { day == store.today }
    var playingAmbience: Ambience? { sound.playingAmbience }
    func isUnlocked(_ texture: OrbTexture) -> Bool { store.isUnlocked(texture) }

    func show(_ mode: Mode) {
        guard isToday || mode == .reading || mode == .confirmingDelete else { return }
        withAnimation(.snappy(duration: 0.28)) { self.mode = mode }
        haptics.tap(0.4)
    }

    // MARK: Düzenleme (anında kaydedilir)

    private func change(_ edit: (inout DayRecord) -> Void) {
        guard isToday, var record else { return }
        edit(&record)
        store.save(record)
        if store.hasStorageError { toaster.show(String(localized: "Değişiklik kaydedilemedi. Telefonda yer açıp yeniden dene.")) }
    }

    func setTexture(_ texture: OrbTexture) {
        change { $0.look.texture = texture }
        sound.play(.clink(volume: 0.07))
    }

    /// Bir rengi küreden çıkarır; kalanlar yeniden %100'e tamamlanır.
    func removeColor(at index: Int) {
        guard let record, record.look.mix.count > 1 else { return }
        let session = PourSession(day: day, look: record.look)
        session.remove(at: index)
        withAnimation(.snappy) { change { $0.look = session.look(texture: record.look.texture) } }
        sound.play(.drop)
        haptics.tap(0.5)
    }

    func toggleAmbience(_ ambience: Ambience) {
        if record?.music == .ambience(ambience) {
            change { $0.music = nil }
            sound.stopAmbience()
        } else {
            link = ""
            change { $0.music = .ambience(ambience) }
            if sound.playingAmbience != ambience { sound.toggle(ambience) }
        }
    }

    private func setLink() {
        let text = link.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.isEmpty {
            if case .link = record?.music { change { $0.music = nil } }
        } else {
            sound.stopAmbience()
            change { $0.music = .link(text) }
        }
    }

    func playPause(_ ambience: Ambience) { sound.toggle(ambience) }

    func importPhoto(_ item: PhotosPickerItem) async {
        guard isToday, let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data),
              let small = await image.byPreparingThumbnail(ofSize: image.fitted(in: 1600)) else {
            toaster.show(String(localized: "Bu görsel açılamadı"))
            return
        }
        store.setPhoto(small, for: day)
        change { $0.hasPhoto = true }
        withAnimation { photo = small }
    }

    func removePhoto() {
        store.setPhoto(nil, for: day)
        change { $0.hasPhoto = false }
        withAnimation { photo = nil }
    }

    // MARK: Silme

    func delete() {
        sound.stopAmbience()
        withAnimation(.spring(duration: 0.4)) { store.delete(day) }
        haptics.warning()
        toaster.show(isToday ? String(localized: "Bugünün küresi silindi") : String(localized: "Kayıt silindi"))
    }

    func close() { sound.stopAmbience() }
}

private extension UIImage {
    func fitted(in side: CGFloat) -> CGSize {
        let k = min(1, side / max(size.width, size.height, 1))
        return CGSize(width: size.width * k, height: size.height * k)
    }
}
