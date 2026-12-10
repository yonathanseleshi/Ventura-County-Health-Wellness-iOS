import Foundation

/// Outcome of a read-only HealthKit step-count query batch.
public struct HealthStepQueryResult: Equatable, Sendable {
    public let records: [ActivityRecord]
    public let deletedSampleUUIDs: [String]
    public let newAnchorData: Data?
    public let observedState: ObservedHealthAccessState
    public let queriedStartDate: DateOnly
    public let queriedEndDate: DateOnly
    public let retrievedAt: Date
    public let isSynthetic: Bool
}

/// Replaceable read-only Apple HealthKit service contract.
///
/// Scope restrictions:
/// - Requests READ access to `HKQuantityType(.stepCount)` ONLY.
/// - NEVER writes steps or requests unrelated health categories.
/// - Respects Apple HealthKit's read-authorization privacy model: completing an
///   authorization prompt is NOT treated as definitive proof that read access was granted.
public protocol HealthKitServiceProtocol: Sendable {
    var isSyntheticAdapter: Bool { get }
    func isHealthDataAvailable() -> Bool
    func requestStepCountReadAuthorization() async throws -> ObservedHealthAccessState
    func fetchStepSamples(
        employeeId: String,
        from startDate: DateOnly,
        to endDate: DateOnly,
        timeZone: TimeZone
    ) async throws -> HealthStepQueryResult
    func fetchIncrementalStepChanges(
        employeeId: String,
        anchorData: Data?,
        timeZone: TimeZone
    ) async throws -> HealthStepQueryResult
}
