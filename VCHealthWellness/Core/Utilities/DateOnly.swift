import Foundation

/// A calendar-date-only value (ISO `YYYY-MM-DD`) with strict calendar validation
/// and DST-safe arithmetic in the configured program time zone (`America/Los_Angeles`).
public struct DateOnly: Hashable, Comparable, Codable, Sendable, CustomStringConvertible {
    public let year: Int
    public let month: Int
    public let day: Int

    public var isoString: String {
        String(format: "%04d-%02d-%02d", year, month, day)
    }

    public var description: String { isoString }

    public init?(year: Int, month: Int, day: Int) {
        guard (1...9999).contains(year), (1...12).contains(month), (1...31).contains(day) else {
            return nil
        }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        let components = DateComponents(year: year, month: month, day: day)
        guard let date = calendar.date(from: components) else { return nil }
        let verified = calendar.dateComponents([.year, .month, .day], from: date)
        guard verified.year == year, verified.month == month, verified.day == day else {
            return nil
        }
        self.year = year
        self.month = month
        self.day = day
    }

    public init?(isoString: String) {
        let parts = isoString.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 3,
              parts[0].count == 4,
              parts[1].count == 2,
              parts[2].count == 2,
              let y = Int(parts[0]),
              let m = Int(parts[1]),
              let d = Int(parts[2]) else {
            return nil
        }
        self.init(year: y, month: m, day: d)
    }

    public init(date: Date, timeZone: TimeZone = Self.programTimeZone) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let comps = calendar.dateComponents([.year, .month, .day], from: date)
        self.year = comps.year ?? 2027
        self.month = comps.month ?? 1
        self.day = comps.day ?? 1
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        guard let parsed = DateOnly(isoString: raw) else {
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Invalid ISO YYYY-MM-DD calendar date: \(raw)"
            )
        }
        self = parsed
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(isoString)
    }

    public static func < (lhs: DateOnly, rhs: DateOnly) -> Bool {
        if lhs.year != rhs.year { return lhs.year < rhs.year }
        if lhs.month != rhs.month { return lhs.month < rhs.month }
        return lhs.day < rhs.day
    }

    /// Provisional program timezone (`America/Los_Angeles`).
    public static let programTimeZone: TimeZone =
        TimeZone(identifier: "America/Los_Angeles") ?? TimeZone(secondsFromGMT: -28800) ?? .current

    /// Returns the start-of-day `Date` in the specified time zone, handling DST transitions safely.
    public func startOfDay(in timeZone: TimeZone = Self.programTimeZone) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let comps = DateComponents(year: year, month: month, day: day)
        return calendar.date(from: comps) ?? Date()
    }

    /// Returns the calendar day offset by `days` using Gregorian calendar arithmetic (DST-safe).
    public func addingDays(_ days: Int) -> DateOnly {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        let base = startOfDay(in: calendar.timeZone)
        let next = calendar.date(byAdding: .day, value: days, to: base) ?? base
        return DateOnly(date: next, timeZone: calendar.timeZone)
    }

    /// Inclusive number of calendar days between `start` and `end`. Returns 0 if `end < start`.
    public static func daysBetweenInclusive(_ start: DateOnly, _ end: DateOnly) -> Int {
        guard end >= start else { return 0 }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        let s = start.startOfDay(in: calendar.timeZone)
        let e = end.startOfDay(in: calendar.timeZone)
        let diff = calendar.dateComponents([.day], from: s, to: e).day ?? 0
        return diff + 1
    }

    /// Enumerates all calendar dates from `start` through `end` inclusive.
    public static func enumerateInclusive(from start: DateOnly, to end: DateOnly) -> [DateOnly] {
        guard end >= start else { return [] }
        let count = daysBetweenInclusive(start, end)
        return (0..<count).map { start.addingDays($0) }
    }

    /// Formats the calendar date for human display (e.g., "July 15, 2027").
    public func formattedLong() -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = Self.programTimeZone
        formatter.dateStyle = .long
        formatter.timeStyle = .none
        return formatter.string(from: startOfDay())
    }

    /// Formats the calendar date concisely (e.g., "Jul 15").
    public func formattedShortMonthDay() -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = Self.programTimeZone
        formatter.dateFormat = "MMM d"
        return formatter.string(from: startOfDay())
    }

    /// Formats the weekday abbreviation (e.g., "Thu").
    public func formattedWeekdayShort() -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = Self.programTimeZone
        formatter.dateFormat = "EEE"
        return formatter.string(from: startOfDay())
    }

    /// Formats month and year (e.g., "July 2027").
    public func formattedMonthYear() -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = Self.programTimeZone
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: startOfDay())
    }

    /// Day of week (1 = Sunday ... 7 = Saturday) in Gregorian calendar.
    public var weekdayIndex: Int {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = Self.programTimeZone
        return calendar.component(.weekday, from: startOfDay())
    }
}
