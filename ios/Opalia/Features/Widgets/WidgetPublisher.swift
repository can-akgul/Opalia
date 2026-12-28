import Foundation
import Observation
import OpaliaCore

/// Arşivi ve eşleşmeyi izler; gösterdikleri değişince widget'ların kürelerini çizip ortak dosyaya bırakır.
/// Çizim uygulamada yapılır, çünkü widget'ın ekran kartına erişimi yoktur.
@MainActor
final class WidgetPublisher {
    private struct Picture: Hashable {
        let look: OrbLook
        let pixels: Int
    }

    private let store: JournalStore
    private let pairing: PairingService
    private let file: WidgetBoardWriting?
    private let canDraw: () -> Bool
    private let draw: (OrbLook, Int) async -> Data?
    private let reload: () -> Void

    private var published: WidgetBoard<OrbLook>?
    /// Son yayının resimleri; değişmeyen küre yeniden çizilmez.
    private var pictures: [Picture: Data] = [:]
    private var isWatching = false
    private var work: Task<Void, Never>?

    /// `file` yoksa (imzasız derleme) hiçbir şey yapmaz. `canDraw`: arka plandayken ekran kartı kullanılamaz.
    init(store: JournalStore, pairing: PairingService, file: WidgetBoardWriting?, canDraw: @escaping () -> Bool,
         draw: @escaping (OrbLook, Int) async -> Data?, reload: @escaping () -> Void) {
        self.store = store
        self.pairing = pairing
        self.file = file
        self.canDraw = canDraw
        self.draw = draw
        self.reload = reload
    }

    /// Uygulama öne gelince çağrılır; sonraki değişiklikleri kendisi izler.
    func refresh() {
        guard let file else { return }
        let board = watchedBoard()
        work?.cancel()
        guard board != published, canDraw() else { return }
        work = Task { await publish(board, to: file) }
    }

    private func watchedBoard() -> WidgetBoard<OrbLook> {
        guard !isWatching else { return board }
        isWatching = true
        return withObservationTracking { board } onChange: { [weak self] in
            // Bildirim değer yerine oturmadan gelir; yeni hali bir sonraki adımda okunur.
            Task { @MainActor [weak self] in
                self?.isWatching = false
                self?.refresh()
            }
        }
    }

    private var board: WidgetBoard<OrbLook> {
        let state: WidgetBoard<OrbLook>.Pairing = switch pairing.state {
        case .unavailable: .unavailable
        case .unpaired: .unpaired
        case let .paired(pair): .paired(.init(mine: store.todayRecord, partner: pair.partnerToday, day: store.today))
        }
        return WidgetBoard(journal: store.journal, day: store.today, pairing: state)
    }

    /// Yarıda kalan yayın eski dosyayı bozmaz; uygulama öne gelince yeniden denenir.
    private func publish(_ board: WidgetBoard<OrbLook>, to file: WidgetBoardWriting) async {
        var drawn: [Picture: Data] = [:]
        do {
            let ready = try await board.map { look, size in
                let picture = Picture(look: look, pixels: size == .small ? 96 : 360)
                if let data = drawn[picture] ?? pictures[picture] {
                    drawn[picture] = data
                    return data
                }
                guard let data = await draw(look, picture.pixels), !Task.isCancelled else { throw CancellationError() }
                drawn[picture] = data
                return data
            }
            try Task.checkCancellation()
            try file.write(ready)
            pictures = drawn
            published = board
            reload()
        } catch {}
    }
}
