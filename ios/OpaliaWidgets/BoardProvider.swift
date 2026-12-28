import Foundation
import OpaliaCore
import WidgetKit

struct BoardEntry: TimelineEntry {
    let date: Date
    let day: DayKey
    /// Uygulama hiç açılmadıysa ya da telefon açıldıktan sonra kilidi henüz çözülmediyse `nil`.
    let board: WidgetBoard<Data>?

    init(date: Date, board: WidgetBoard<Data>?) {
        self.date = date
        day = DayKey(date: date)
        self.board = board?.on(day)
    }
}

/// Uygulama her değişiklikte widget'ları yeniler; burada yalnızca gece yarısı beklenir.
struct BoardProvider: TimelineProvider {
    private var board: WidgetBoard<Data>? { WidgetBoardFile()?.read() }

    func placeholder(in context: Context) -> BoardEntry { BoardEntry(date: .now, board: nil) }

    func getSnapshot(in context: Context, completion: @escaping (BoardEntry) -> Void) {
        completion(BoardEntry(date: .now, board: board))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<BoardEntry>) -> Void) {
        let now = Date.now
        guard let board else {
            return completion(Timeline(entries: [BoardEntry(date: now, board: nil)], policy: .after(now.addingTimeInterval(30 * 60))))
        }
        let midnight = Calendar.current.startOfDay(for: (DayKey(date: now) + 1).date)
        completion(Timeline(entries: [now, midnight].map { BoardEntry(date: $0, board: board) }, policy: .atEnd))
    }
}
