import Foundation

/// Saat diliminden bağımsız takvim günü. Kayıtların kimliğidir.
public struct DayKey: Hashable, Comparable, Codable, Sendable, CustomStringConvertible, Identifiable {
    /// 1 Ocak 1970'ten bu yana geçen gün.
    public let number: Int

    public var id: Int { number }

    public init(number: Int) { self.number = number }

    public init(year: Int, month: Int, day: Int) {
        // Miladi takvim için bilinen tamsayı dönüşümü (Howard Hinnant).
        let shift = (month - 1) >= 0 ? (month - 1) / 12 : -((12 - month) / 12)
        let m = month - shift * 12, y = year + shift - (m <= 2 ? 1 : 0)
        let era = (y >= 0 ? y : y - 399) / 400, yoe = y - era * 400
        let doy = (153 * (m + (m > 2 ? -3 : 9)) + 2) / 5 + day - 1
        number = era * 146_097 + yoe * 365 + yoe / 4 - yoe / 100 + doy - 719_468
    }

    public init(date: Date, calendar: Calendar = .current) {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        let c = gregorian.dateComponents([.year, .month, .day], from: date)
        self.init(year: c.year ?? 1970, month: c.month ?? 1, day: c.day ?? 1)
    }

    public init?(string: String) {
        let parts = string.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        self.init(year: parts[0], month: parts[1], day: parts[2])
        guard description == string else { return nil }
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let text = try container.decode(String.self)
        guard let key = DayKey(string: text) else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Geçersiz gün: \(text)")
        }
        self = key
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(description)
    }

    public var components: (year: Int, month: Int, day: Int) {
        let z = number + 719_468
        let era = (z >= 0 ? z : z - 146_096) / 146_097, doe = z - era * 146_097
        let yoe = (doe - doe / 1460 + doe / 36_524 - doe / 146_096) / 365
        let doy = doe - (365 * yoe + yoe / 4 - yoe / 100), mp = (5 * doy + 2) / 153
        let month = mp + (mp < 10 ? 3 : -9)
        return (yoe + era * 400 + (month <= 2 ? 1 : 0), month, doy - (153 * mp + 2) / 5 + 1)
    }

    public var year: Int { components.year }
    public var month: Int { components.month }
    public var day: Int { components.day }
    public var monthKey: MonthKey { MonthKey(year: year, month: month) }

    /// Pazartesi 0, pazar 6.
    public var weekday: Int { ((number + 3) % 7 + 7) % 7 }
    public var monday: DayKey { self - weekday }
    public var week: ClosedRange<DayKey> { monday...(monday + 6) }

    public var description: String {
        let c = components
        func pad(_ v: Int, _ width: Int) -> String {
            let text = String(v)
            return String(repeating: "0", count: max(0, width - text.count)) + text
        }
        return "\(pad(c.year, 4))-\(pad(c.month, 2))-\(pad(c.day, 2))"
    }

    /// Yerel takvimde öğlen; biçimlendirme için güvenli an.
    public var date: Date {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = .current
        let c = components
        return gregorian.date(from: DateComponents(year: c.year, month: c.month, day: c.day, hour: 12)) ?? Date(timeIntervalSince1970: Double(number) * 86_400)
    }

    /// Günün küre deseni. Aynı gün her zaman aynı sarmalla başlar.
    public var orbSeed: UInt32 {
        description.utf8.reduce(UInt32(2_166_136_261)) { ($0 ^ UInt32($1)) &* 16_777_619 } % 100_000 + 1
    }

    public static func < (a: DayKey, b: DayKey) -> Bool { a.number < b.number }
    public static func + (day: DayKey, count: Int) -> DayKey { DayKey(number: day.number + count) }
    public static func - (day: DayKey, count: Int) -> DayKey { DayKey(number: day.number - count) }
}

public struct MonthKey: Hashable, Comparable, Sendable {
    public let year: Int
    public let month: Int

    public init(year: Int, month: Int) {
        let index = year * 12 + month - 1
        self.year = Int((Double(index) / 12).rounded(.down))
        self.month = index - self.year * 12 + 1
    }

    public var first: DayKey { DayKey(year: year, month: month, day: 1) }
    public var last: DayKey { (self + 1).first - 1 }
    public var days: ClosedRange<DayKey> { first...last }
    public var count: Int { last.number - first.number + 1 }

    /// Takvim yaprağındaki hücreler: tam haftalar, taşan günler dahil.
    public var gridDays: [DayKey] {
        let start = first.monday, end = last.monday + 6
        return (start.number...end.number).map(DayKey.init(number:))
    }

    private var index: Int { year * 12 + month }
    public static func < (a: MonthKey, b: MonthKey) -> Bool { a.index < b.index }
    public static func + (key: MonthKey, count: Int) -> MonthKey { MonthKey(year: key.year, month: key.month + count) }
}
