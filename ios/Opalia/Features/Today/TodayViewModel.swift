import Observation
import OpaliaCore
import SwiftUI

/// Bugün ekranının mantığı: döküm, karıştırma, geri alma, kaydetme ve gün dönümü.
@MainActor @Observable
final class TodayViewModel {
    /// `empty` ve `done` sade ekrandır; raf yalnızca `pouring` sırasında görünür.
    enum Phase { case empty, pouring, done }

    private(set) var phase = Phase.empty
    private(set) var mix: [ColorShare] = []
    /// O an dökülen rengin sırası.
    private(set) var activeIndex: Int?
    /// Raftan kalkmış şişe
    private(set) var airbornePotion: String?
    private(set) var canUndo = false
    private(set) var isActive = false
    /// Reddedilen şişe kısa süre sallanır.
    private(set) var refusal: (potion: String, count: Int) = ("", 0)
    /// Karıştırırken parmağın aldığı yol; her yarım yarıçapta bir artar.
    private(set) var strokes = 0
    var isAskingDiscard = false
    var showsShelfTip = false

    @ObservationIgnored let scene: PourScene
    @ObservationIgnored private let store: JournalStore
    @ObservationIgnored private let sound: SoundPlaying
    @ObservationIgnored private let haptics: HapticsPlaying
    @ObservationIgnored private let motion: MotionSensing
    @ObservationIgnored private let pairing: PairingService
    @ObservationIgnored private let toaster: Toaster
    @ObservationIgnored private var session: PourSession { didSet { scene.session = session } }
    @ObservationIgnored private var pendingRecord: DayRecord?
    @ObservationIgnored private var isStroking = false
    @ObservationIgnored private var stir: (last: SIMD2<Float>, travelled: Float, hasMoved: Bool)?

    init(store: JournalStore, sound: SoundPlaying, haptics: HapticsPlaying, motion: MotionSensing, pairing: PairingService, toaster: Toaster) {
        self.store = store
        self.sound = sound
        self.haptics = haptics
        self.motion = motion
        self.pairing = pairing
        self.toaster = toaster
        session = PourSession(day: store.today)
        scene = PourScene(session: session, motion: motion)
        scene.events = { [weak self] in self?.handle($0) }
        restoreDraft()
        if phase != .pouring { loadToday() }
    }

    // MARK: Oturum

    var day: DayKey { store.today }
    var week: [DayKey] { (0..<7).map { store.today.monday + $0 } }
    var potions: [Potion] { store.shelf.visible }
    func potions(in row: ShelfRow) -> [Potion] { store.shelf.visible(in: row) }
    var streak: Int { store.streak }
    var isFirstOrb: Bool { store.journal.isEmpty && mix.isEmpty }
    func record(for day: DayKey) -> DayRecord? { store.journal[day] }

    private func loadToday() {
        let record = store.todayRecord
        session = PourSession(day: store.today, look: record?.look)
        scene.texture = record?.look.texture ?? (store.isUnlocked(store.settings.lastTexture) ? store.settings.lastTexture : .glass)
        phase = record == nil ? .empty : .done
        isAskingDiscard = false
        publish()
    }

    /// Kayıt başka bir ekrandan değiştiyse küreyi yeniler.
    func syncWithStore() {
        guard phase != .pouring, pendingRecord == nil else { return }
        if store.todayRecord?.look != currentLook || (store.todayRecord == nil) != (phase == .empty) { loadToday() }
    }

    private var currentLook: OrbLook? { session.isEmpty ? nil : session.look(texture: scene.texture) }

    private func publish() {
        let next = session.mix
        if next.percents != mix.percents || next.map(\.id) != mix.map(\.id) || next.map(\.name) != mix.map(\.name) { mix = next }
        if activeIndex != session.activeIndex { activeIndex = session.activeIndex }
        if canUndo != session.canUndo { canUndo = session.canUndo }
        if isActive != scene.isActive { isActive = scene.isActive }
    }

    func appear() {
        scene.isCalm = UIAccessibility.isReduceMotionEnabled
        motion.start()
        refreshDay()
        syncWithStore()
    }

    func disappear() {
        motion.stop()
        silenceStroke()
        finishSave()
    }

    func render(_ frame: CanvasFrame, _ encoder: MTLRenderCommandEncoder) {
        scene.render(frame, encoder)
        followStroke()
        publish()
    }

    func celebrate() {
        scene.celebrate()
        sound.play(.chime)
        haptics.success()
    }

    // MARK: Döküm

    func press(_ potion: Potion, from frame: CGRect) {
        scene.finishReturn()
        guard !scene.isBusy, phase == .pouring else { return }
        guard session.canPour(potionID: potion.id, color: potion.color) else {
            refusal = (potion.id, refusal.count + 1)
            haptics.warning()
            toaster.show(String(localized: "Bir kürede en fazla \(ColorField.maxColors) renk olur"))
            return
        }
        isAskingDiscard = false
        airbornePotion = potion.id
        isActive = true
        scene.lift(potion, from: frame)
        sound.play(.pop)
        haptics.tap(0.6)
    }

    func release() { scene.release() }

    /// Raf kaymaya başlamadan havadan dönen şişe yerine oturur. Döküm sürüyorsa raf kaymaz.
    func grabShelf() -> Bool {
        scene.finishReturn()
        return !scene.isBusy
    }

    /// Kayan raftan bir şişe geçti.
    func brushShelf() { haptics.tap(0.18) }

    /// VoiceOver için: tek hareketle ölçülü bir döküm.
    func pourOnce(_ potion: Potion, from frame: CGRect) {
        press(potion, from: frame)
        Task {
            try? await Task.sleep(for: .seconds(1.1))
            release()
        }
    }

    private func handle(_ event: PourScene.Event) {
        switch event {
        case .pourStarted:
            sound.startPour()
            haptics.startPour()
        case let .pouring(held):
            sound.updatePour(level: session.level)
            haptics.updatePour(0.25 + 0.55 * min(1, held / 1.9))
        case let .pourEnded(isDrop):
            sound.stopPour()
            haptics.stopPour()
            if isDrop { sound.play(.drop) }
        case .landed:
            airbornePotion = nil
            sound.play(.clink())
            haptics.tap(0.8)
        case .flightLanded:
            guard pendingRecord != nil else { return }
            sound.play(.tick)
            haptics.tick()
        case .flightEnded:
            finishSave()
        }
    }

    // MARK: Karıştırma

    func stir(at point: CGPoint) {
        guard phase == .pouring, !session.isEmpty else { return }
        let p = scene.orbPoint(point), length = (p * p).sum().squareRoot()
        guard var current = stir else {
            if length < 1.05 { stir = (p, 0, false) }
            return
        }
        let delta = p - current.last, distance = (delta * delta).sum().squareRoot()
        guard distance > 0.012 else { return }
        if !current.hasMoved {
            current.hasMoved = true
            session.beginStir()
        }
        if length < 1.1 { session.stir(at: current.last, by: delta) }
        if length < 0.95 { scene.shimmer(at: point) }
        if length < 1.1 { scene.touch.move(Double(distance)) }
        current.travelled += distance
        if current.travelled > 0.5 {
            current.travelled = 0
            strokes += 1
            haptics.tap(0.28)
        }
        current.last = p
        stir = current
    }

    func endStir() {
        stir = nil
        session.endStir()
    }

    /// Ses ve titreşim parmağın hızını izler, parmak durunca kendiliğinden söner.
    private func followStroke() {
        let energy = scene.touch.energy
        guard energy > 0.03 else { return silenceStroke() }
        if !isStroking {
            isStroking = true
            sound.startStir()
            haptics.startStir()
        }
        sound.updateStir(energy: energy)
        haptics.updateStir(0.15 + 0.85 * energy)
    }

    private func silenceStroke() {
        guard isStroking else { return }
        isStroking = false
        sound.stopStir()
        haptics.stopStir()
    }

    // MARK: Düzeltme

    func undo() {
        scene.finishReturn()
        guard !scene.isBusy, session.undo() else { return }
        sound.play(.drop)
        haptics.tap(0.5)
    }

    func leave() {
        scene.finishReturn()
        guard !scene.isBusy else { return }
        if session.canUndo { withAnimation(.spring(duration: 0.3)) { isAskingDiscard = true } } else { discard() }
    }

    func discard() {
        withAnimation(.spring(duration: 0.4)) { loadToday() }
        store.draft = nil
    }

    /// Rafı açar: boş günde ilk döküm, dolu günde kürenin üstüne ekleme.
    func startPouring() {
        guard phase != .pouring, pendingRecord == nil else { return }
        withAnimation(.spring(duration: 0.4)) { phase = .pouring }
    }

    // MARK: Kayıt

    private var hasUnsavedPour: Bool { phase == .pouring && session.canUndo && !session.isEmpty }

    private func makeRecord() -> DayRecord {
        let look = session.look(texture: scene.texture)
        guard var record = store.journal[session.day] else { return DayRecord(day: session.day, look: look) }
        record.look = look
        return record
    }

    func save(to slot: CGRect) {
        scene.finishReturn()
        guard phase == .pouring, !session.isEmpty, !scene.isBusy else { return }
        // Uçuş bitmeden uygulama kapanırsa kayıt taslaktan geri gelir.
        pendingRecord = makeRecord()
        store.draft = pendingRecord
        session.seal()
        isAskingDiscard = false
        sound.play(.chime)
        haptics.success()
        scene.flyOrb(to: slot)
        isActive = true
        withAnimation(.spring(duration: 0.5)) { phase = .done }
    }

    private func finishSave() {
        guard let record = pendingRecord else { return }
        pendingRecord = nil
        let isFirst = store.journal.isEmpty
        withAnimation(.spring(duration: 0.4, bounce: 0.35)) { store.save(record) }
        // Yazılamadıysa taslak durur; uygulama yeniden açılınca küre geri gelir.
        if store.hasStorageError { warnStorage() } else { store.draft = nil }
        store.arrival = record.day
        if isFirst, !store.settings.hasSeenShelfTip {
            store.update { $0.hasSeenShelfTip = true }
            withAnimation(.spring) { showsShelfTip = true }
        }
        Task { await pairing.share(PartnerPayload(sharing: record)) }
    }

    private func warnStorage() { toaster.show(String(localized: "Küre kaydedilemedi. Telefonda yer açıp yeniden dene.")) }

    // MARK: Gün dönümü ve arka plan

    /// Gece yarısı: kaydedilmemiş döküm başladığı güne yazılır ve kilitlenir.
    func refreshDay() {
        store.refreshToday()
        guard store.today != session.day else { return }
        let unsaved = pendingRecord ?? (hasUnsavedPour ? makeRecord() : nil)
        pendingRecord = nil
        if let unsaved {
            store.save(unsaved)
            if store.hasStorageError { warnStorage() } else { toaster.show(String(localized: "Gün bitti. \(unsaved.day.dayAndMonth) küren kaydedildi.")) }
        }
        if unsaved == nil || !store.hasStorageError { store.draft = nil }
        loadToday()
    }

    /// Uygulamadan çıkılırken süren kayıt hemen biter; widget'ın küresi arka plana geçince çizilemez.
    func resignActive() { finishSave() }

    func enterBackground() {
        release()
        silenceStroke()
        finishSave()
        if hasUnsavedPour { store.draft = makeRecord() }
        sound.stopAmbience()
    }

    private func restoreDraft() {
        guard let draft = store.draft else { return }
        if draft.day == store.today {
            session = PourSession(day: draft.day, look: store.current(draft.look))
            scene.texture = draft.look.texture
            phase = .pouring
            publish()
        } else {
            store.save(draft)
            if !store.hasStorageError { store.draft = nil }
        }
    }
}
