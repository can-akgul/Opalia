import Foundation

/// Widget'a dokununca uygulamada açılan yer.
enum AppLink: String, CaseIterable {
    case today, week, month, pair

    private static let scheme = "opalia"

    var url: URL { URL(string: "\(Self.scheme)://\(rawValue)")! }

    init?(url: URL) {
        guard url.scheme == Self.scheme, let host = url.host() else { return nil }
        self.init(rawValue: host)
    }
}
