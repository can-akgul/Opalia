/// Ana ekran widget'larının gösterdiği her şey. Uygulama `OrbLook` ile kurar, küreleri çizer ve widget'a yalnızca resimleri bırakır.
/// Not, fotoğraf, müzik ve duygu adları bu türde yer almadığı için widget'a ulaşamaz.
public struct WidgetBoard<Orb> {
    public enum Size: Sendable { case small, large }

    public struct Period {
        public let orb: Orb
        public let dayCount: Int
    }

    public struct Pair {
        public let mine: Orb?
        public let partner: Orb?
        /// İkisi de doldurunca doğan Ortak Küre
        public let shared: Orb?

        /// Partnerin küresi, kendi küreni doldurana kadar sisli kalır.
        public var isVeiled: Bool { mine == nil && partner != nil }
    }

    public enum Pairing {
        case unavailable
        case unpaired
        case paired(Pair)
    }

    public let day: DayKey
    /// Boş cam
    public let empty: Orb
    public let today: Orb?
    public let week: Period?
    /// Pazartesiden pazara
    public let weekDays: [Orb?]
    /// Ayın birinden son gününe
    public let monthDays: [Orb?]
    public let pairing: Pairing
}

extension WidgetBoard.Period: Codable where Orb: Codable {}
extension WidgetBoard.Pair: Codable where Orb: Codable {}
extension WidgetBoard.Pairing: Codable where Orb: Codable {}
extension WidgetBoard: Codable where Orb: Codable {}
extension WidgetBoard.Period: Equatable where Orb: Equatable {}
extension WidgetBoard.Pair: Equatable where Orb: Equatable {}
extension WidgetBoard.Pairing: Equatable where Orb: Equatable {}
extension WidgetBoard: Equatable where Orb: Equatable {}
extension WidgetBoard.Period: Sendable where Orb: Sendable {}
extension WidgetBoard.Pair: Sendable where Orb: Sendable {}
extension WidgetBoard.Pairing: Sendable where Orb: Sendable {}
extension WidgetBoard: Sendable where Orb: Sendable {}

extension WidgetBoard {
    /// Uygulama açılmadan gün değişirse aynı tahtanın o günkü hali: biten gün, hafta ve ay boşalır.
    public func on(_ day: DayKey) -> WidgetBoard {
        guard day != self.day else { return self }
        let isSameWeek = day.monday == self.day.monday, isSameMonth = day.monthKey == self.day.monthKey
        var pairing = pairing
        if case .paired = pairing { pairing = .paired(Pair(mine: nil, partner: nil, shared: nil)) }
        return WidgetBoard(day: day, empty: empty, today: nil, week: isSameWeek ? week : nil,
                           weekDays: isSameWeek ? weekDays : weekDays.map { _ in nil },
                           monthDays: isSameMonth ? monthDays : Array(repeating: nil, count: day.monthKey.count), pairing: pairing)
    }

    /// Her küreyi başka bir türe çevirir; haftanın ve ayın günleri küçük, kalanı büyük gösterilir.
    public func map<New>(_ transform: (Orb, Size) async throws -> New) async rethrows -> WidgetBoard<New> {
        func large(_ orb: Orb?) async throws -> New? {
            guard let orb else { return nil }
            return try await transform(orb, .large)
        }
        func period(_ period: Period?) async throws -> WidgetBoard<New>.Period? {
            guard let period else { return nil }
            return WidgetBoard<New>.Period(orb: try await transform(period.orb, .large), dayCount: period.dayCount)
        }
        func small(_ orbs: [Orb?]) async throws -> [New?] {
            var days: [New?] = []
            for orb in orbs {
                if let orb { days.append(try await transform(orb, .small)) } else { days.append(nil) }
            }
            return days
        }
        let pairing: WidgetBoard<New>.Pairing
        switch self.pairing {
        case .unavailable: pairing = .unavailable
        case .unpaired: pairing = .unpaired
        case let .paired(pair): pairing = .paired(.init(mine: try await large(pair.mine), partner: try await large(pair.partner), shared: try await large(pair.shared)))
        }
        return WidgetBoard<New>(day: day, empty: try await transform(empty, .large), today: try await large(today), week: try await period(week),
                                weekDays: try await small(weekDays), monthDays: try await small(monthDays), pairing: pairing)
    }
}

extension WidgetBoard.Pair where Orb == OrbLook {
    /// Partnerin dünkü küresi bugünün yerine geçmez.
    public init(mine: DayRecord?, partner: PartnerPayload?, day: DayKey) {
        let partner = partner.flatMap { $0.day == day ? $0 : nil }
        self.mine = mine?.look
        self.partner = partner?.look
        shared = mine.flatMap { mine in partner.flatMap { SharedOrb.look(mine: mine, partner: $0) } }
    }
}

extension WidgetBoard where Orb == OrbLook {
    public init(journal: Journal, day: DayKey, pairing: Pairing) {
        func period(_ summary: OrbSummary?) -> Period? { summary.map { Period(orb: $0.look, dayCount: $0.dayCount) } }
        self.day = day
        empty = OrbLook(seed: 0, mix: [])
        today = journal[day]?.look
        week = period(journal.weekSummary(containing: day))
        weekDays = (0..<7).map { journal[day.monday + $0]?.look }
        monthDays = (0..<day.monthKey.count).map { journal[day.monthKey.first + $0]?.look }
        self.pairing = pairing
    }
}
