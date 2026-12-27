import Foundation

/// Şişe silueti. Renkleri ayırt edemeyenler için ikinci işarettir.
public enum BottleShape: Int, Codable, CaseIterable, Sendable {
    case round, square, cone, gourd
}

/// Döküm rafının sırası: üstte iyi gelen, altta zorlayan duygular.
public enum ShelfRow: String, Codable, CaseIterable, Sendable { case upper, lower }

extension Emotion {
    public var row: ShelfRow {
        switch self {
        case .joy, .excitement, .hope, .love, .pride, .peace, .focus: .upper
        case .tired, .longing, .sad, .anxiety, .anger: .lower
        }
    }
}

public struct Potion: Codable, Hashable, Identifiable, Sendable {
    public let id: String
    /// Kullanıcının verdiği ad. Hazır iksirde `nil` ise yerelleştirilmiş ad görünür.
    public var customName: String?
    public var color: HexColor
    public let shape: BottleShape
    /// Elle değiştirilen hazır iksirlere palet dokunmaz.
    public var isEdited = false
    public var isHidden = false
    /// Kullanıcının seçtiği sıra. `nil` ise duygunun kendi sırası geçerlidir; eski kayıtlarda da boştur.
    public var chosenRow: ShelfRow?

    public var emotion: Emotion? { Emotion(rawValue: id) }
    public var row: ShelfRow { chosenRow ?? emotion?.row ?? .upper }
}

/// Kullanıcının iksirleri. Döküm rafı iki sıradır, toplam yeri sınırlıdır.
public struct PotionShelf: Codable, Hashable, Sendable {
    public static let capacity = 14
    public static let minimum = 2

    public private(set) var theme: PaletteTheme
    public private(set) var potions: [Potion]

    public init(theme: PaletteTheme = .cosmic) {
        self.theme = theme
        potions = Self.defaults(theme)
    }

    private static func defaults(_ theme: PaletteTheme) -> [Potion] {
        Emotion.allCases.enumerated().map { index, emotion in
            Potion(id: emotion.rawValue, color: theme.apply(to: emotion.color), shape: shape(index))
        }
    }

    private static func shape(_ index: Int) -> BottleShape { BottleShape.allCases[index % BottleShape.allCases.count] }

    public var visible: [Potion] { Array(potions.lazy.filter { !$0.isHidden }.prefix(Self.capacity)) }
    public func visible(in row: ShelfRow) -> [Potion] { visible.filter { $0.row == row } }
    public var isFull: Bool { visible.count >= Self.capacity }
    public var nextShape: BottleShape { Self.shape(potions.count) }

    public subscript(id: String) -> Potion? { potions.first { $0.id == id } }

    public mutating func apply(_ theme: PaletteTheme) {
        self.theme = theme
        for index in potions.indices where !potions[index].isEdited {
            if let emotion = potions[index].emotion { potions[index].color = theme.apply(to: emotion.color) }
        }
    }

    @discardableResult
    public mutating func add(name: String, color: HexColor, row: ShelfRow = .upper, id: String = UUID().uuidString) -> Potion {
        let potion = Potion(id: id, customName: name, color: color.legible, shape: nextShape, isHidden: isFull, chosenRow: row)
        potions.append(potion)
        return potion
    }

    /// `name` boş bırakılırsa mevcut ad korunur.
    public mutating func edit(_ id: String, name: String?, color: HexColor) {
        guard let index = potions.firstIndex(where: { $0.id == id }) else { return }
        if let name { potions[index].customName = name }
        potions[index].isEdited = potions[index].isEdited || name != nil || potions[index].color != color
        potions[index].color = color
    }

    public mutating func move(_ id: String, to row: ShelfRow) {
        guard let index = potions.firstIndex(where: { $0.id == id }), potions[index].row != row else { return }
        potions[index].chosenRow = row
    }

    public enum VisibilityError: Error { case tooFew, full }

    public mutating func setHidden(_ hidden: Bool, for id: String) throws {
        guard let index = potions.firstIndex(where: { $0.id == id }), potions[index].isHidden != hidden else { return }
        if hidden, visible.count <= Self.minimum { throw VisibilityError.tooFew }
        if !hidden, isFull { throw VisibilityError.full }
        potions[index].isHidden = hidden
    }

    /// Hazır iksirleri ilk haline döndürür, kullanıcının ekledikleri kalır.
    public mutating func restoreDefaults() {
        potions = Self.defaults(theme) + potions.filter { $0.emotion == nil }
        for index in potions.indices.dropFirst(Self.capacity) { potions[index].isHidden = true }
    }

    /// Kürede karışabilecek kadar yakın renkteki iksir.
    public func lookalike(of color: HexColor, excluding id: String?) -> Potion? {
        visible.filter { $0.id != id }
            .map { ($0, $0.color.distance(to: color)) }
            .filter { $0.1 < 0.07 }
            .min { $0.1 < $1.1 }?.0
    }
}
