import Foundation

/// Centralized injectable clock separating simulated stakeholder demonstration dates
/// from real device time used in isolated Native HealthKit Diagnostic Mode.
public protocol ApplicationClock: Sendable {
    var now: Date { get }
    var today: DateOnly { get }
    var timeZone: TimeZone { get }
    var isSimulated: Bool { get }
    func isoString(for date: Date) -> String
}

public extension ApplicationClock {
    var nowIso: String {
        isoString(for: now)
    }

    func isoString(for date: Date) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.timeZone = timeZone
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.string(from: date)
    }
}

/// Deterministic clock fixed to July 15, 2027 (America/Los_Angeles) for demonstration parity
/// with the Ventura County Health & Wellness Angular Web application.
public struct SimulatedApplicationClock: ApplicationClock {
    public let timeZone: TimeZone
    public let today: DateOnly
    public let now: Date
    public let isSimulated: Bool = true

    public init(
        simulatedDate: DateOnly = DateOnly(year: 2027, month: 7, day: 15)!,
        hour: Int = 14,
        minute: Int = 20,
        timeZone: TimeZone = DateOnly.programTimeZone
    ) {
        self.timeZone = timeZone
        self.today = simulatedDate
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let comps = DateComponents(
            year: simulatedDate.year,
            month: simulatedDate.month,
            day: simulatedDate.day,
            hour: hour,
            minute: minute
        )
        self.now = calendar.date(from: comps) ?? simulatedDate.startOfDay(in: timeZone)
    }
}

/// Real device clock used strictly when isolated Native HealthKit Diagnostic Mode is enabled.
public struct SystemApplicationClock: ApplicationClock {
    public let timeZone: TimeZone
    public let isSimulated: Bool = false

    public init(timeZone: TimeZone = DateOnly.programTimeZone) {
        self.timeZone = timeZone
    }

    public var now: Date { Date() }
    public var today: DateOnly { DateOnly(date: Date(), timeZone: timeZone) }
}
