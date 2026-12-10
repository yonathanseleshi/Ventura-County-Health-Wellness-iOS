import Foundation

/// Replaceable backend activity upload contract.
/// Default implementation simulates idempotent upload acknowledgments for demonstration mode.
public struct ActivityUploadAck: Equatable, Sendable {
    public let batchKey: String
    public let acceptedCount: Int
    public let rejectedManualCount: Int
    public let acknowledgedAt: String
}

public protocol HealthActivityUploadRepository: Sendable {
    func uploadBatch(
        employeeId: String,
        batchKey: String,
        records: [ActivityRecord],
        deletedSampleUUIDs: [String]
    ) async throws -> ActivityUploadAck
}

public final class MockHealthActivityUploadRepository: HealthActivityUploadRepository, @unchecked Sendable {
    public var simulateOfflineError: Bool = false

    public init() {}

    public func uploadBatch(
        employeeId: String,
        batchKey: String,
        records: [ActivityRecord],
        deletedSampleUUIDs: [String]
    ) async throws -> ActivityUploadAck {
        if simulateOfflineError {
            throw AppError.networkUnavailable
        }
        let evaluated = records.map { ActivityIncentiveRules.evaluateRecordEligibility($0, evaluatedAt: Date()) }
        let accepted = evaluated.filter { $0.disposition == .accepted }.count
        let excludedManual = evaluated.filter { $0.disposition == .excludedManual }.count
        return ActivityUploadAck(
            batchKey: batchKey,
            acceptedCount: accepted,
            rejectedManualCount: excludedManual,
            acknowledgedAt: SyntheticDatasetFixture.simulatedNowIso
        )
    }
}
