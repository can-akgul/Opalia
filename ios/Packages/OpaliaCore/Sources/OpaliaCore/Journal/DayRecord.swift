import Foundation

/// Yerleşik, internetsiz çalan ortam sesleri.
public enum Ambience: String, CaseIterable, Codable, Sendable {
    case rain, ocean, forest, fireplace
}

public enum DayMusic: Codable, Hashable, Sendable {
    case ambience(Ambience)
    case link(String)
}

/// Bir günün kaydı. Fotoğraf ayrı dosyada durur.
public struct DayRecord: Codable, Hashable, Identifiable, Sendable {
    public let day: DayKey
    public var look: OrbLook
    public var note: String
    public var music: DayMusic?
    public var hasPhoto: Bool

    public var id: DayKey { day }

    public init(day: DayKey, look: OrbLook, note: String = "", music: DayMusic? = nil, hasPhoto: Bool = false) {
        self.day = day
        self.look = look
        self.note = note
        self.music = music
        self.hasPhoto = hasPhoto
    }

    public var hasDetails: Bool { !note.isEmpty || music != nil || hasPhoto }
}
