import Observation
import OpaliaCore
import SwiftUI

/// Ay ya da yıl bitince toplu küreyi kendiliğinden hazırlar ve bir kez önerir.
@MainActor @Observable
final class RecapViewModel {
    @ObservationIgnored private let store: JournalStore
    @ObservationIgnored private let haptics: HapticsPlaying

    init(store: JournalStore, haptics: HapticsPlaying) {
        self.store = store
        self.haptics = haptics
    }

    private var due: Recap? { store.journal.recapDue(today: store.today, seen: store.settings.seenRecaps) }

    var offer: PeriodSummary? {
        switch due {
        case let .month(month): .month(month, in: store.journal)
        case let .year(year): .year(year, in: store.journal)
        case nil: nil
        }
    }

    /// Bir kez açılan ya da kapatılan öneri geri gelmez; özet takvimde durur.
    func finish() {
        guard let due else { return }
        haptics.tap(0.5)
        store.update { $0.seenRecaps.insert(due.id) }
    }
}

struct RecapBanner: View {
    let offer: PeriodSummary
    let onOpen: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            Button(action: onOpen) {
                HStack(spacing: 12) {
                    OrbImage(look: offer.summary.look, size: 44)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(offer.period) küren hazır").font(.rounded(16, .heavy)).foregroundStyle(Color.ink)
                        Text("Video, poster ve arka plan olarak paylaş").font(.rounded(13)).foregroundStyle(Color.muted)
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(PressScaleStyle())
            .accessibilityIdentifier("recap")
            Button(action: onDismiss) {
                Image(systemName: "xmark").font(.system(size: 13, weight: .bold)).foregroundStyle(Color.muted).frame(width: 40, height: 44).contentShape(Rectangle())
            }
            .buttonStyle(PressScaleStyle())
            .accessibilityLabel(Text("Kapat"))
            .accessibilityIdentifier("dismiss-recap")
        }
        .padding(.leading, 12)
        .padding(.trailing, 4)
        .padding(.vertical, 8)
        .background(.surface, in: RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(Color.gold.opacity(0.35)))
    }
}
