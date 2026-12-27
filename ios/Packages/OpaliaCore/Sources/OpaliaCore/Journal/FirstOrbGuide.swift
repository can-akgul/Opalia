/// İlk küreyi birlikte dolduran anlatımın adımları.
/// Düğmeyle değil, kullanıcı hareketi yapınca ilerler; hangi adımda olduğunu kürenin halinden bulur.
public struct FirstOrbGuide: Hashable, Sendable {
    public enum Step: String, CaseIterable, Sendable {
        case pour, blend, stir, save, farewell

        /// Anlatılan adımlar; veda sayılmaz.
        public static let lessons: [Step] = [.pour, .blend, .stir, .save]
        public var canSkip: Bool { self == .blend || self == .stir }
    }

    /// Kürenin o anki hali.
    public struct Moment: Hashable, Sendable {
        public var colors: Int
        public var isPouring: Bool
        /// Parmağın kürede aldığı yol, yarım yarıçaplık vuruşlarla.
        public var strokes: Int
        public var isSaved: Bool

        public init(colors: Int = 0, isPouring: Bool = false, strokes: Int = 0, isSaved: Bool = false) {
            self.colors = colors
            self.isPouring = isPouring
            self.strokes = strokes
            self.isSaved = isSaved
        }
    }

    public static let strokesToLearn = 3

    public private(set) var step = Step.pour

    public init() {}

    /// Adım değiştiyse `true` döner.
    @discardableResult
    public mutating func observe(_ moment: Moment) -> Bool {
        let before = step
        if moment.isSaved {
            step = .farewell
        } else if !moment.isPouring, step != .farewell {
            switch step {
            case _ where moment.colors == 0: step = .pour // geri alınıp boşaldıysa başa döner
            case .pour: step = .blend
            case .blend where moment.colors > 1: step = .stir
            case .stir where moment.strokes >= Self.strokesToLearn: step = .save
            default: break
            }
        }
        return step != before
    }

    public mutating func skip() {
        switch step {
        case .blend: step = .stir
        case .stir: step = .save
        default: break
        }
    }
}
