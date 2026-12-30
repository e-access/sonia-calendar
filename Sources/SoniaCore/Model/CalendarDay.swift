import Foundation

/// A date without a time or a time zone, such as the date printed on a vaccination certificate.
/// Encodes as `YYYY-MM-DD`, so a stored day never shifts when the phone changes time zone.
nonisolated public struct CalendarDay: Hashable, Sendable {
    public let year: Int
    public let month: Int
    public let day: Int

    /// Returns nil when the date does not exist, such as 31 April.
    public init?(year: Int, month: Int, day: Int) {
        guard (1...9999).contains(year), (1...12).contains(month), day >= 1 else { return nil }
        let first = DateComponents(year: year, month: month, day: 1)
        guard let start = Self.gregorian.date(from: first),
              let length = Self.gregorian.range(of: .day, in: .month, for: start)?.count,
              day <= length else { return nil }
        self.year = year
        self.month = month
        self.day = day
    }

    /// The day that contains this instant on the given calendar.
    public init(_ date: Date, in calendar: Calendar) {
        var gregorian = Self.gregorian
        gregorian.timeZone = calendar.timeZone
        let parts = gregorian.dateComponents([.year, .month, .day], from: date)
        year = parts.year!
        month = parts.month!
        day = parts.day!
    }

    /// Reads exactly `YYYY-MM-DD`.
    public init?(_ iso: String) {
        let bytes = Array(iso.utf8)
        let dash = UInt8(ascii: "-")
        guard bytes.count == 10, bytes[4] == dash, bytes[7] == dash else { return nil }
        func number(_ range: Range<Int>) -> Int? {
            var value = 0
            for byte in bytes[range] {
                guard (UInt8(ascii: "0")...UInt8(ascii: "9")).contains(byte) else { return nil }
                value = value * 10 + Int(byte - UInt8(ascii: "0"))
            }
            return value
        }
        guard let year = number(0..<4), let month = number(5..<7), let day = number(8..<10) else { return nil }
        self.init(year: year, month: month, day: day)
    }

    /// The start of this day in the calendar's time zone, for display and for notifications.
    public func date(in calendar: Calendar) -> Date {
        var gregorian = Self.gregorian
        gregorian.timeZone = calendar.timeZone
        let parts = DateComponents(year: year, month: month, day: day)
        return gregorian.startOfDay(for: gregorian.date(from: parts)!)
    }

    public func adding(days: Int) -> CalendarDay {
        let start = date(in: Self.gregorian)
        return CalendarDay(Self.gregorian.date(byAdding: .day, value: days, to: start)!, in: Self.gregorian)
    }

    /// Whole days from this day to the other one. Negative when the other day is earlier.
    public func days(until other: CalendarDay) -> Int {
        Self.gregorian.dateComponents([.day], from: date(in: Self.gregorian), to: other.date(in: Self.gregorian)).day!
    }

    public var iso: String {
        func padded(_ value: Int, _ width: Int) -> String {
            let digits = String(value)
            return String(repeating: "0", count: max(0, width - digits.count)) + digits
        }
        return "\(padded(year, 4))-\(padded(month, 2))-\(padded(day, 2))"
    }

    private static let gregorian: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }()
}

nonisolated extension CalendarDay: Comparable {
    public static func < (left: CalendarDay, right: CalendarDay) -> Bool {
        (left.year, left.month, left.day) < (right.year, right.month, right.day)
    }
}

nonisolated extension CalendarDay: CustomStringConvertible {
    public var description: String { iso }
}

nonisolated extension CalendarDay: Codable {
    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let text = try container.decode(String.self)
        guard let value = CalendarDay(text) else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Not a YYYY-MM-DD date: \(text)")
        }
        self = value
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(iso)
    }
}

/// A wall-clock time for daily medication.
nonisolated public struct TimeOfDay: Hashable, Codable, Sendable, Comparable {
    public let hour: Int
    public let minute: Int

    public init?(hour: Int, minute: Int) {
        guard (0..<24).contains(hour), (0..<60).contains(minute) else { return nil }
        self.hour = hour
        self.minute = minute
    }

    private enum CodingKeys: String, CodingKey { case hour, minute }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let hour = try container.decode(Int.self, forKey: .hour)
        let minute = try container.decode(Int.self, forKey: .minute)
        guard let value = TimeOfDay(hour: hour, minute: minute) else {
            throw DecodingError.dataCorruptedError(forKey: .hour, in: container,
                                                   debugDescription: "Not a time of day: \(hour):\(minute)")
        }
        self = value
    }

    public static func < (left: TimeOfDay, right: TimeOfDay) -> Bool {
        (left.hour, left.minute) < (right.hour, right.minute)
    }
}
