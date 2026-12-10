import Foundation
import Observation

/// Progress snapshot for bounded 365-day historical retrieval operations.
public struct HistoricalSyncProgress: Equatable, Sendable {
    public var isRunning: Bool = false
    public var requestedStart: DateOnly
    public var requestedEnd: DateOnly
    public var completedChunks: Int = 0
    public var totalChunks: Int = 4
    public var retrievedSamples: Int = 0
    public var statusMessage: String = ""
    public var isPartial: Bool = false
    public var errorMessage: String? = nil

    public var fractionCompleted: Double {
        guard totalChunks > 0 else { return 0 }
        return min(1.0, Double(completedChunks) / Double(totalChunks))
    }
}

/// Centralized native synchronization coordinator.
///
/// Orchestrates HealthKit authorization, foreground/manual sync, incremental anchor updates,
/// bounded 365-day historical recovery, offline pending queue retries, and distinct operational
/// timestamps without embedding orchestration logic inside SwiftUI views.
@MainActor
@Observable
public final class HealthSyncCoordinator {
    public private(set) var isSyncing: Bool = false
    public private(set) var lastSyncFeedback: String? = nil
    public private(set) var lastSyncError: String? = nil
    public private(set) var pendingBatches: [LocalPendingActivityBatch] = []
    public private(set) var localCheckpoint: LocalSyncCheckpoint? = nil
    public private(set) var historicalProgress: HistoricalSyncProgress
    public var isOfflineSimulationEnabled: Bool = false

    private let healthKitService: HealthKitServiceProtocol
    private let uploadRepository: HealthActivityUploadRepository
    private let connectionRepository: HealthConnectionRepository
    private let syncRepository: HealthSyncRepository
    private let clock: ApplicationClock
    private var activeHistoricalTask: Task<Void, Never>?

    public init(
        healthKitService: HealthKitServiceProtocol,
        uploadRepository: HealthActivityUploadRepository,
        connectionRepository: HealthConnectionRepository,
        syncRepository: HealthSyncRepository,
        clock: ApplicationClock
    ) {
        self.healthKitService = healthKitService
        self.uploadRepository = uploadRepository
        self.connectionRepository = connectionRepository
        self.syncRepository = syncRepository
        self.clock = clock
        self.historicalProgress = HistoricalSyncProgress(
            requestedStart: clock.today.addingDays(-364),
            requestedEnd: clock.today
        )
    }

    public var isUsingSyntheticHealthKit: Bool {
        healthKitService.isSyntheticAdapter
    }

    /// Initiates read-only Apple Health step authorization and updates observed connection state.
    public func connectAppleHealth(employeeId: String) async throws -> HealthConnection {
        let observed = try await healthKitService.requestStepCountReadAuthorization()
        let existing = try await connectionRepository.fetchHealthConnection(employeeId: employeeId)
        var updated = existing ?? HealthConnection(
            id: "HC-\(employeeId)",
            employeeId: employeeId,
            provider: .appleHealthKit,
            mobileAppVersion: "0.1.0-scaffold (iOS)",
            osVersion: "iOS 17+",
            associationStatus: .connected,
            observedAccessState: observed,
            syncStatus: .activityReceived,
            linkedAt: SyntheticDatasetFixture.simulatedNowIso,
            lastNativeRetrievalAt: nil,
            lastBackendUploadAt: nil,
            lastBackendValidationAt: nil,
            lastAppRefreshAt: SyntheticDatasetFixture.simulatedNowIso,
            pendingLocalBatchCount: 0,
            pendingBackendValidationDays: 0
        )
        updated.associationStatus = .connected
        updated.observedAccessState = observed
        updated.linkedAt = updated.linkedAt ?? SyntheticDatasetFixture.simulatedNowIso
        updated.syncStatus = .syncPending
        let saved = try await connectionRepository.updateHealthConnection(updated)
        lastSyncFeedback = healthKitService.isSyntheticAdapter
            ? "Apple Health authorization flow simulated (demonstration mode). Run Sync Now to retrieve synthetic activity."
            : "Apple Health authorization prompt completed. Note: iOS does not disclose definitive read grants until activity is queried."
        lastSyncError = nil
        return saved
    }

    /// Executes a manual or foreground incremental sync with idempotent batching and checkpoint safety.
    /// Checkpoint advances ONLY after upload acknowledgment succeeds.
    public func performSyncNow(employeeId: String, mode: SyncRun.Mode = .manual) async -> SyncRun? {
        guard !isSyncing else { return nil }
        isSyncing = true
        lastSyncError = nil
        defer { isSyncing = false }

        let startedIso = SyntheticDatasetFixture.simulatedNowIso
        let startDate = clock.today.addingDays(-2)
        let endDate = clock.today

        do {
            let queryResult = try await healthKitService.fetchIncrementalStepChanges(
                employeeId: employeeId,
                anchorData: localCheckpoint?.opaqueAnchorData,
                timeZone: clock.timeZone
            )

            let batchKey = "BATCH-\(employeeId)-\(UUID().uuidString.prefix(8))"
            if isOfflineSimulationEnabled {
                let pending = LocalPendingActivityBatch(
                    id: batchKey,
                    localEmployeeKey: employeeId,
                    batchKey: batchKey,
                    recordCount: queryResult.records.count,
                    rangeStart: startDate,
                    rangeEnd: endDate,
                    retryCount: 0,
                    nextRetryAt: clock.now.addingTimeInterval(300),
                    state: "queued_offline"
                )
                pendingBatches.append(pending)
                if var conn = try await connectionRepository.fetchHealthConnection(employeeId: employeeId) {
                    conn.lastNativeRetrievalAt = startedIso
                    conn.pendingLocalBatchCount = pendingBatches.count
                    conn.syncStatus = .syncPending
                    _ = try await connectionRepository.updateHealthConnection(conn)
                }
                lastSyncError = "Network offline (simulated). \(queryResult.records.count) records queued locally for retry."
                return nil
            }

            let ack = try await uploadRepository.uploadBatch(
                employeeId: employeeId,
                batchKey: batchKey,
                records: queryResult.records,
                deletedSampleUUIDs: queryResult.deletedSampleUUIDs
            )

            // Advance opaque checkpoint ONLY after upload acknowledgment succeeds
            localCheckpoint = LocalSyncCheckpoint(
                localConnectionKey: "HC-\(employeeId)",
                queryFingerprint: "steps-v1",
                opaqueAnchorData: queryResult.newAnchorData,
                baselineDate: endDate,
                updatedAt: clock.now
            )
            pendingBatches.removeAll { $0.localEmployeeKey == employeeId }

            let run = SyncRun(
                id: "SYNC-\(UUID().uuidString.prefix(8))",
                connectionId: "HC-\(employeeId)",
                employeeId: employeeId,
                mode: mode,
                requestedStart: startDate,
                requestedEnd: endDate,
                status: .succeeded,
                startedAt: startedIso,
                completedAt: ack.acknowledgedAt,
                retrievedCount: queryResult.records.count,
                acceptedCount: ack.acceptedCount,
                rejectedManualCount: ack.rejectedManualCount,
                errorCode: nil,
                isSyntheticDemoRun: queryResult.isSynthetic
            )
            try await syncRepository.recordSyncRun(run)
            try await syncRepository.resolveSyncIssues(employeeId: employeeId)

            if var conn = try await connectionRepository.fetchHealthConnection(employeeId: employeeId) {
                conn.observedAccessState = queryResult.observedState
                conn.lastNativeRetrievalAt = startedIso
                conn.lastBackendUploadAt = ack.acknowledgedAt
                conn.lastBackendValidationAt = ack.acknowledgedAt
                conn.lastAppRefreshAt = ack.acknowledgedAt
                conn.pendingLocalBatchCount = 0
                conn.syncStatus = .recentlySynced
                _ = try await connectionRepository.updateHealthConnection(conn)
            }

            lastSyncFeedback = queryResult.isSynthetic
                ? "Simulated sync complete: \(ack.acceptedCount) records accepted."
                : "Native HealthKit query complete: \(queryResult.records.count) samples observed locally (isolated dev mode)."
            return run
        } catch {
            let failedRun = SyncRun(
                id: "SYNC-ERR-\(UUID().uuidString.prefix(6))",
                connectionId: "HC-\(employeeId)",
                employeeId: employeeId,
                mode: mode,
                requestedStart: startDate,
                requestedEnd: endDate,
                status: .failed,
                startedAt: startedIso,
                completedAt: nil,
                retrievedCount: 0,
                acceptedCount: 0,
                rejectedManualCount: 0,
                errorCode: "SYNC_FAILED",
                isSyntheticDemoRun: healthKitService.isSyntheticAdapter
            )
            try? await syncRepository.recordSyncRun(failedRun)
            lastSyncError = error.localizedDescription
            return failedRun
        }
    }

    /// Executes bounded 365-day historical activity retrieval with progress reporting and cancellation.
    public func runHistoricalRecovery(employeeId: String, lookbackDays: Int = 365) async {
        activeHistoricalTask?.cancel()
        let endDate = clock.today
        let startDate = endDate.addingDays(-(max(1, lookbackDays) - 1))
        let totalChunks = 4

        historicalProgress = HistoricalSyncProgress(
            isRunning: true,
            requestedStart: startDate,
            requestedEnd: endDate,
            completedChunks: 0,
            totalChunks: totalChunks,
            retrievedSamples: 0,
            statusMessage: "Starting 365-day historical activity retrieval...",
            isPartial: false,
            errorMessage: nil
        )

        let chunkSize = max(1, lookbackDays / totalChunks)
        var totalRetrieved = 0
        var totalAccepted = 0

        for chunk in 0..<totalChunks {
            if Task.isCancelled {
                historicalProgress.isRunning = false
                historicalProgress.isPartial = chunk > 0
                historicalProgress.statusMessage = "Historical retrieval cancelled after \(chunk) of \(totalChunks) windows."
                return
            }
            let chunkStart = startDate.addingDays(chunk * chunkSize)
            let chunkEnd = chunk == totalChunks - 1 ? endDate : min(endDate, chunkStart.addingDays(chunkSize - 1))
            do {
                let result = try await healthKitService.fetchStepSamples(
                    employeeId: employeeId,
                    from: chunkStart,
                    to: chunkEnd,
                    timeZone: clock.timeZone
                )
                totalRetrieved += result.records.count
                if !isOfflineSimulationEnabled {
                    let ack = try await uploadRepository.uploadBatch(
                        employeeId: employeeId,
                        batchKey: "HIST-\(employeeId)-\(chunk)",
                        records: result.records,
                        deletedSampleUUIDs: []
                    )
                    totalAccepted += ack.acceptedCount
                }
                historicalProgress.completedChunks = chunk + 1
                historicalProgress.retrievedSamples = totalRetrieved
                historicalProgress.statusMessage = "Processed window \(chunk + 1) of \(totalChunks) (\(chunkStart.formattedShortMonthDay()) – \(chunkEnd.formattedShortMonthDay()))."
            } catch {
                historicalProgress.isRunning = false
                historicalProgress.isPartial = chunk > 0
                historicalProgress.errorMessage = error.localizedDescription
                historicalProgress.statusMessage = "Historical retrieval interrupted."
                return
            }
        }

        let run = SyncRun(
            id: "SYNC-HIST-\(UUID().uuidString.prefix(6))",
            connectionId: "HC-\(employeeId)",
            employeeId: employeeId,
            mode: .recovery,
            requestedStart: startDate,
            requestedEnd: endDate,
            status: isOfflineSimulationEnabled ? .partial : .succeeded,
            startedAt: SyntheticDatasetFixture.simulatedNowIso,
            completedAt: SyntheticDatasetFixture.simulatedNowIso,
            retrievedCount: totalRetrieved,
            acceptedCount: totalAccepted,
            rejectedManualCount: 0,
            errorCode: isOfflineSimulationEnabled ? "OFFLINE_QUEUED" : nil,
            isSyntheticDemoRun: healthKitService.isSyntheticAdapter
        )
        try? await syncRepository.recordSyncRun(run)

        historicalProgress.isRunning = false
        historicalProgress.isPartial = isOfflineSimulationEnabled
        historicalProgress.statusMessage = isOfflineSimulationEnabled
            ? "Retrieved \(totalRetrieved) records locally; upload pending connectivity."
            : "Completed 365-day historical retrieval (\(totalAccepted) accepted records)."
    }

    public func cancelHistoricalRecovery() {
        activeHistoricalTask?.cancel()
        historicalProgress.isRunning = false
        historicalProgress.isPartial = historicalProgress.completedChunks > 0
        historicalProgress.statusMessage = "Historical synchronization cancelled."
    }
}
