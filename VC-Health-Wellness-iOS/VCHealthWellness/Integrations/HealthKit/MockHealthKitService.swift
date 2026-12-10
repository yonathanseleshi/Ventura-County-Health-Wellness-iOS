import Foundation

/// Default stakeholder demonstration HealthKit adapter.
/// Generates synthetic retrieval outcomes without touching real Apple Health data.
public final class MockHealthKitService: HealthKitServiceProtocol, @unchecked Sendable {
    public let isSyntheticAdapter: Bool = true

    public var simulatedAvailable: Bool = true
    public var simulatedShouldFailNextQuery: Bool = false
    public var simulatedEmptyResult: Bool = false

    private let clock: ApplicationClock

    public init(clock: ApplicationClock = SimulatedApplicationClock()) {
        self.clock = clock
    }

    public func isHealthDataAvailable() -> Bool {
        simulatedAvailable
    }

    public func requestStepCountReadAuthorization() async throws -> ObservedHealthAccessState {
        guard simulatedAvailable else {
            throw AppError.healthKitUnavailable
        }
        return .authorizationRequestCompleted
    }

    public func fetchStepSamples(
        employeeId: String,
        from startDate: DateOnly,
        to endDate: DateOnly,
        timeZone: TimeZone
    ) async throws -> HealthStepQueryResult {
        guard simulatedAvailable else {
            throw AppError.healthKitUnavailable
        }
        if simulatedShouldFailNextQuery {
            throw AppError.healthKitRetrievalFailed("Simulated HealthKit retrieval timeout (demo mode).")
        }
        if simulatedEmptyResult {
            return HealthStepQueryResult(
                records: [],
                deletedSampleUUIDs: [],
                newAnchorData: Data("mock-anchor-empty".utf8),
                observedState: .noActivityReturned,
                queriedStartDate: startDate,
                queriedEndDate: endDate,
                retrievedAt: clock.now,
                isSynthetic: true
            )
        }

        let dates = DateOnly.enumerateInclusive(from: startDate, to: min(endDate, clock.today))
        let sampleRecords: [ActivityRecord] = dates.suffix(14).enumerated().map { idx, date in
            let dayStart = date.startOfDay(in: timeZone)
            let dayEnd = dayStart.addingTimeInterval(3600 * 12)
            let steps = 5300 + ((idx * 419) % 3400)
            return ActivityRecord(
                id: "MOCK-HK-\(employeeId)-\(date.isoString)",
                healthKitSampleUUID: "DEMO-UUID-\(date.isoString)",
                employeeId: employeeId,
                activityTypeCode: "steps",
                stepCount: steps,
                startDate: dayStart,
                endDate: dayEnd,
                sourceBundleIdentifier: "com.apple.health",
                sourceDisplayName: "Apple Watch Series 10 (Demo)",
                sourceVersion: "11.4",
                deviceModel: "Watch7,4",
                wasUserEntered: false,
                provenance: .automaticSupported,
                retrievedAt: clock.now
            )
        }

        return HealthStepQueryResult(
            records: sampleRecords,
            deletedSampleUUIDs: [],
            newAnchorData: Data("mock-anchor-\(endDate.isoString)".utf8),
            observedState: sampleRecords.isEmpty ? .noActivityReturned : .activityReceived,
            queriedStartDate: startDate,
            queriedEndDate: endDate,
            retrievedAt: clock.now,
            isSynthetic: true
        )
    }

    public func fetchIncrementalStepChanges(
        employeeId: String,
        anchorData: Data?,
        timeZone: TimeZone
    ) async throws -> HealthStepQueryResult {
        let start = clock.today.addingDays(-2)
        return try await fetchStepSamples(employeeId: employeeId, from: start, to: clock.today, timeZone: timeZone)
    }
}
