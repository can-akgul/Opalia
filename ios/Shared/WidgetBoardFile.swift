import Foundation
import OpaliaCore

protocol WidgetBoardWriting {
    func write(_ board: WidgetBoard<Data>) throws
}

/// Uygulamanın çizdiği, widget'ların okuduğu tek dosya. Uygulamanın arşivi buraya konmaz.
struct WidgetBoardFile: WidgetBoardWriting {
    static let group = "group.com.opalia.app"

    let url: URL

    init(folder: URL) { url = folder.appending(path: "widgets.plist") }

    /// Ortak klasör yalnızca imzalı uygulamada vardır.
    init?() {
        guard let folder = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: Self.group) else { return nil }
        self.init(folder: folder)
    }

    func read() -> WidgetBoard<Data>? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? PropertyListDecoder().decode(WidgetBoard<Data>.self, from: data)
    }

    func write(_ board: WidgetBoard<Data>) throws {
        let encoder = PropertyListEncoder()
        encoder.outputFormat = .binary
        // Widget telefon kilitliyken de yenilenir; arşivin aksine dosya ilk kilit açılışından sonra okunabilir kalır.
        try encoder.encode(board).write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        var values = URLResourceValues(), file = url
        values.isExcludedFromBackup = true
        try file.setResourceValues(values)
    }
}
