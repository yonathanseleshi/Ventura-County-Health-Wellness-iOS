import Foundation

/// Acknowledgment from an activity batch processing boundary.
/// In Demonstration Mode, simulates idempotent backend upload acknowledgment.
/// In Native HealthKit Diagnostic Mode, represents local-only ephemeral inspection with NO backend upload.
public struct ActivityUploadAck: Equatable, Sendable {
    public let scope: HealthSyncScope
    public let batchKey: String
    public let acceptedCount: Int
    public let rejectedManualCount: Int
    public let reviewRequiredCount: Int
    public let localProcessedAt: String
    /// Nil when operating in local-only Native HealthKit Diagnostic Mode (no backend upload).
    public let backendAcknowledgedAt: String?
    /// Nil when operating in local-only Native HealthKit Diagnostic Mode (no backend validation).
    public let backendValidatedAt: String?
    /// True when the repository recognized a previously acknowledged `(scope, batchKey)` pair.
    public let wasAlreadyAcknowledged: Bool
}

public protocol HealthActivityUploadRepository: Sendable {
    func uploadBatch(
        scope: HealthSyncScope,
        batchKey: String,
        records: [ActivityRecord],
        deletedSampleUUIDs: [String]
    ) async throws -> ActivityUploadAck
}

/// Demonstration-only mock upload repository simulating idempotent acknowledgments
/// keyed by `(scope.stableKey, batchKey)` using the injected `ApplicationClock`.
public actor MockHealthActivityUploadRepository: HealthActivityUploadRepository {
    private let clock: ApplicationClock
    private var simulateOfflineError: Bool = false
    private var acknowledgedByKey: [String: ActivityUploadAck] = [:]

    public init(clock: ApplicationClock) {
        self.clock = clock
    }

    public func setSimulateOfflineError(_ value: Bool) {
        simulateOfflineError = value
    }

    public func resetAcknowledgedBatches() {
        acknowledgedByKey.removeAll()
    }

    public func uploadBatch(
        scope: HealthSyncScope,
        batchKey: String,
        records: [ActivityRecord],
        deletedSampleUUIDs: [String]
    ) async throws -> ActivityUploadAck {
        guard scope.syncMode == .demonstration else {
            throw AppError.validationFailed("MockHealthActivityUploadRepository only accepts demonstration-mode batches.")
        }
        if simulateOfflineError {
            throw AppError.networkUnavailable
        }

        let compositeKey = "\(scope.stableKey)::\(batchKey)"
        if let existing = acknowledgedByKey[compositeKey] {
            return ActivityUploadAck(
                scope: existing.scope,
                batchKey: existing.batchKey,
                acceptedCount: existing.acceptedCount,
                rejectedManualCount: existing.rejectedManualCount,
                reviewRequiredCount: existing.reviewRequiredCount,
                localProcessedAt: existing.localProcessedAt,
                backendAcknowledgedAt: existing.backendAcknowledgedAt,
                backendValidatedAt: existing.backendValidatedAt,
                wasAlreadyAcknowledged: true
            )
        }

        let now = clock.now
        let nowIso = clock.isoString(for: now)
        let evaluated = records.map { ActivityIncentiveRules.evaluateRecordEligibility($0, evaluatedAt: now) }
        let accepted = evaluated.filter { $0.disposition == .accepted }.count
        let excludedManual = evaluated.filter { $0.disposition == .excludedManual }.count
        let reviewRequired = evaluated.filter { $0.disposition == .reviewRequired }.count

        let ack = ActivityUploadAck(
            scope: scope,
            batchKey: batchKey,
            acceptedCount: accepted,
            rejectedManualCount: excludedManual,
            reviewRequiredCount: reviewRequired,
            localProcessedAt: nowIso,
            backendAcknowledgedAt: nowIso,
            backendValidatedAt: nowIso,
            wasAlreadyAcknowledged: false
        )
        acknowledgedByKey[compositeKey] = ack
        return ack
    }
}

/// Strictly isolated local-only diagnostic store for Native HealthKit Diagnostic Mode.
///
/// Guarantees:
/// - Uses isolated diagnostic identity (`DIAG-LOCAL-DEVICE`) and connection (`HC-DIAG-LOCAL-DEVICE`).
/// - Ephemeral in-memory only (never persisted to `UserDefaults` or demonstration fixtures).
/// - NEVER mutates synthetic employee step totals, incentive progress, or demo sync history.
/// - NEVER transmits real Apple Health data to external APIs.
/// - NEVER fabricates production backend upload or validation timestamps.
public actor LocalDiagnosticHealthStore: HealthConnectionRepository, HealthSyncRepository, HealthActivityUploadRepository {
    public static let diagnosticSubjectId = "DIAG-LOCAL-DEVICE"
    public static let diagnosticConnectionId = "HC-DIAG-LOCAL-DEVICE"

    private let clock: ApplicationClock
    private var connection: HealthConnection?
    private var observedSources: [ActivitySource] = []
    private var diagnosticRuns: [SyncRun] = []
    private var diagnosticCoverage: SyncCoverage?
    private var diagnosticIssues: [SyncIssue] = []
    private var processedBatchKeys: [String: ActivityUploadAck] = [:]

    public init(clock: ApplicationClock = SystemApplicationClock()) {
        self.clock = clock
    }

    public func reset() {
        connection = nil
        observedSources.removeAll()
        diagnosticRuns.removeAll()
        diagnosticCoverage = nil
        diagnosticIssues.removeAll()
        processedBatchKeys.removeAll()
    }

    // MARK: - HealthConnectionRepository

    public func fetchHealthConnection(employeeId: String) async throws -> HealthConnection? {
        connection
    }

    public func fetchCapabilitySnapshot(connectionId: String) async throws -> HealthCapabilitySnapshot? {
        guard let connection, connection.id == connectionId else { return nil }
        return HealthCapabilitySnapshot(
            id: "CAP-DIAG-LOCAL",
            connectionId: connection.id,
            observedAt: connection.lastNativeRetrievalAt ?? clock.nowIso,
            availability: "local_device",
            stepAccess: connection.observedAccessState.rawValue,
            historyAccess: "up_to_365_days_subject_to_device_history",
            backgroundAccess: "unverified_scaffold_boundary",
            evidenceNote: "Native HealthKit Diagnostic Mode (local-only). Real Apple Health queries are inspected locally without uploading to any backend or mutating synthetic employee data."
        )
    }

    public func fetchActivitySources(connectionId: String) async throws -> [ActivitySource] {
        guard connectionId == Self.diagnosticConnectionId else { return [] }
        return observedSources
    }

    public func updateHealthConnection(_ updated: HealthConnection) async throws -> HealthConnection {
        var sanitized = updated
        // Never fabricate backend timestamps in local-only diagnostic mode
        sanitized.lastBackendUploadAt = nil
        sanitized.lastBackendValidationAt = nil
        connection = sanitized
        return sanitized
    }

    // MARK: - HealthSyncRepository

    public func fetchSyncRuns(employeeId: String) async throws -> [SyncRun] {
        diagnosticRuns.sorted { $0.startedAt > $1.startedAt }
    }

    public func fetchSyncCoverage(connectionId: String) async throws -> SyncCoverage? {
        guard connectionId == Self.diagnosticConnectionId else { return nil }
        return diagnosticCoverage
    }

    public func fetchSyncIssues(employeeId: String) async throws -> [SyncIssue] {
        diagnosticIssues.filter { $0.status == "open" }
    }

    public func recordSyncRun(_ run: SyncRun) async throws {
        diagnosticRuns.insert(run, at: 0)
    }

    public func updateSyncCoverage(_ coverage: SyncCoverage) async throws {
        diagnosticCoverage = coverage
    }

    public func resolveSyncIssues(employeeId: String) async throws {
        let nowIso = clock.nowIso
        diagnosticIssues = diagnosticIssues.map { issue in
            SyncIssue(
                id: issue.id,
                connectionId: issue.connectionId,
                employeeId: issue.employeeId,
                syncRunId: issue.syncRunId,
                category: issue.category,
                severity: issue.severity,
                status: "resolved",
                occurredAt: issue.occurredAt,
                resolvedAt: nowIso,
                sanitizedDetails: issue.sanitizedDetails,
                recommendedAction: issue.recommendedAction
            )
        }
    }

    // MARK: - HealthActivityUploadRepository (Local-Only Diagnostic Processing)

    public func uploadBatch(
        scope: HealthSyncScope,
        batchKey: String,
        records: [ActivityRecord],
        deletedSampleUUIDs: [String]
    ) async throws -> ActivityUploadAck {
        guard scope.syncMode == .nativeDiagnostic else {
            throw AppError.validationFailed("LocalDiagnosticHealthStore only accepts native diagnostic batches.")
        }
        let compositeKey = "\(scope.stableKey)::\(batchKey)"
        if let existing = processedBatchKeys[compositeKey] {
            return ActivityUploadAck(
                scope: existing.scope,
                batchKey: existing.batchKey,
                acceptedCount: existing.acceptedCount,
                rejectedManualCount: existing.rejectedManualCount,
                reviewRequiredCount: existing.reviewRequiredCount,
                localProcessedAt: existing.localProcessedAt,
                backendAcknowledgedAt: nil,
                backendValidatedAt: nil,
                wasAlreadyAcknowledged: true
            )
        }

        let now = clock.now
        let nowIso = clock.isoString(for: now)
        let evaluated = records.map { ActivityIncentiveRules.evaluateRecordEligibility($0, evaluatedAt: now) }
        let accepted = evaluated.filter { $0.disposition == .accepted }.count
        let excludedManual = evaluated.filter { $0.disposition == .excludedManual }.count
        let reviewRequired = evaluated.filter { $0.disposition == .reviewRequired }.count

        // Record observed source metadata locally (without declaring final County eligibility policy)
        var byOrigin = Dictionary(uniqueKeysWithValues: observedSources.map { ($0.originatingAppId, $0) })
        for rec in records {
            let disposition: ActivitySource.EligibilityDisposition =
                rec.provenance == .identifiableManualEntry ? .excludedManual : .reviewRequired
            byOrigin[rec.sourceBundleIdentifier] = ActivitySource(
                id: "DIAG-SRC-\(rec.sourceBundleIdentifier)",
                connectionId: Self.diagnosticConnectionId,
                provider: .appleHealthKit,
                originatingAppId: rec.sourceBundleIdentifier,
                displayName: rec.sourceDisplayName,
                sourceType: rec.deviceModel?.localizedCaseInsensitiveContains("watch") == true ? .watch : .phone,
                eligibilityDisposition: disposition,
                lastSeenAt: nowIso
            )
        }
        observedSources = Array(byOrigin.values).sorted { $0.displayName < $1.displayName }

        let ack = ActivityUploadAck(
            scope: scope,
            batchKey: batchKey,
            acceptedCount: accepted,
            rejectedManualCount: excludedManual,
            reviewRequiredCount: reviewRequired,
            localProcessedAt: nowIso,
            backendAcknowledgedAt: nil,
            backendValidatedAt: nil,
            wasAlreadyAcknowledged: false
        )
        processedBatchKeys[compositeKey] = ack
        return ack
    }
}
