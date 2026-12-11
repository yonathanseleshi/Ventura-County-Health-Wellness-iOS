import Foundation
import Observation

/// Progress snapshot for bounded historical retrieval operations.
public struct HistoricalSyncProgress: Equatable, Sendable {
    public enum Phase: String, Equatable, Sendable {
        case idle
        case running
        case completed
        case partial
        case cancelled
        case failed
    }

    public var phase: Phase = .idle
    public var requestedStart: DateOnly
    public var requestedEnd: DateOnly
    public var completedChunks: Int = 0
    public var totalChunks: Int = 4
    public var retrievedSamples: Int = 0
    public var pendingProcessingSamples: Int = 0
    public var acknowledgedSamples: Int = 0
    public var statusMessage: String = ""
    public var errorMessage: String? = nil

    public var isRunning: Bool { phase == .running }
    public var isPartial: Bool { phase == .partial }

    public var fractionCompleted: Double {
        guard totalChunks > 0 else { return 0 }
        return min(1.0, Double(completedChunks) / Double(totalChunks))
    }
}

/// Centralized native synchronization coordinator.
///
/// Enforces:
/// - Strict scope isolation (`HealthSyncScope`) for checkpoints and pending batches.
/// - Serialized operation coordination preventing concurrent checkpoint mutation across
///   manual sync, foreground sync, historical recovery, retries, mode transitions, and sign-out.
/// - Genuine `Task` ownership and cancellation for historical retrieval with operation-token guards.
/// - Complete prototype pending-batch retention with deterministic stable batch identifiers for retries.
/// - Strict injected `ApplicationClock` usage (no mixed synthetic/real timestamps).
@MainActor
@Observable
public final class HealthSyncCoordinator {
    public let syncMode: HealthSyncMode
    public let installationId: String

    public private(set) var isSyncing: Bool = false
    public private(set) var lastSyncFeedback: String? = nil
    public private(set) var lastSyncError: String? = nil
    public private(set) var checkpointsByScope: [HealthSyncScope: LocalSyncCheckpoint] = [:]
    public private(set) var pendingBatchesByScope: [HealthSyncScope: [LocalPendingActivityBatch]] = [:]
    public private(set) var historicalProgress: HistoricalSyncProgress
    public var isOfflineSimulationEnabled: Bool = false

    private let healthKitService: HealthKitServiceProtocol
    private let uploadRepository: HealthActivityUploadRepository
    private let connectionRepository: HealthConnectionRepository
    private let syncRepository: HealthSyncRepository
    private let clock: ApplicationClock

    private var activeOperationToken: UUID?
    private var activeHistoricalTask: Task<Void, Never>?
    private var activeSyncTask: Task<SyncRun?, Never>?
    private var nextIncrementalSequenceByScope: [HealthSyncScope: Int] = [:]

    public init(
        syncMode: HealthSyncMode = .demonstration,
        installationId: String = "INST-LOCAL-PROTOTYPE",
        healthKitService: HealthKitServiceProtocol,
        uploadRepository: HealthActivityUploadRepository,
        connectionRepository: HealthConnectionRepository,
        syncRepository: HealthSyncRepository,
        clock: ApplicationClock
    ) {
        self.syncMode = syncMode
        self.installationId = installationId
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

    /// Queries availability from the currently active HealthKit adapter (never hardcoded to mock).
    public var isHealthDataAvailable: Bool {
        healthKitService.isHealthDataAvailable()
    }

    /// Resolves the active subject ID: in Native HealthKit Diagnostic Mode, real device data
    /// is strictly bound to `DIAG-LOCAL-DEVICE` and NEVER associated with synthetic employees.
    public func resolvedSubjectId(for employeeId: String) -> String {
        syncMode == .nativeDiagnostic ? LocalDiagnosticHealthStore.diagnosticSubjectId : employeeId
    }

    public func resolvedConnectionId(for employeeId: String) -> String {
        syncMode == .nativeDiagnostic ? LocalDiagnosticHealthStore.diagnosticConnectionId : "HC-\(employeeId)"
    }

    public func scope(for employeeId: String, queryFingerprint: String = "steps-v1") -> HealthSyncScope {
        HealthSyncScope(
            installationId: installationId,
            subjectId: resolvedSubjectId(for: employeeId),
            connectionId: resolvedConnectionId(for: employeeId),
            platform: .appleHealthKit,
            queryFingerprint: queryFingerprint,
            syncMode: syncMode
        )
    }

    public func checkpoint(for scope: HealthSyncScope) -> LocalSyncCheckpoint? {
        guard let existing = checkpointsByScope[scope], existing.scope == scope else {
            return nil
        }
        return existing
    }

    public func pendingBatches(for employeeId: String) -> [LocalPendingActivityBatch] {
        let currentScope = scope(for: employeeId)
        return (pendingBatchesByScope[currentScope] ?? []).filter { $0.state != .acknowledged && $0.state != .cancelled }
    }

    public var allPendingBatchCount: Int {
        pendingBatchesByScope.values.flatMap { $0 }.filter { $0.state != .acknowledged && $0.state != .cancelled }.count
    }

    /// Cancels all in-flight operations and clears transient UI feedback/errors.
    /// Called on sign-out, session expiration, persona switch, demo reset, and mode transitions.
    public func cancelAndResetTransientState(reason: String? = nil, clearScopedState: Bool = false) {
        activeOperationToken = nil
        activeHistoricalTask?.cancel()
        activeHistoricalTask = nil
        activeSyncTask?.cancel()
        activeSyncTask = nil
        isSyncing = false
        lastSyncFeedback = nil
        lastSyncError = nil
        historicalProgress = HistoricalSyncProgress(
            phase: reason == nil ? .idle : .cancelled,
            requestedStart: clock.today.addingDays(-364),
            requestedEnd: clock.today,
            completedChunks: 0,
            totalChunks: 4,
            retrievedSamples: 0,
            pendingProcessingSamples: 0,
            acknowledgedSamples: 0,
            statusMessage: reason ?? "",
            errorMessage: nil
        )
        if clearScopedState {
            checkpointsByScope.removeAll()
            pendingBatchesByScope.removeAll()
            nextIncrementalSequenceByScope.removeAll()
        }
    }

    // MARK: - Connect Apple Health

    /// Initiates read-only Apple Health step authorization and updates observed connection state.
    /// Surfaces errors explicitly rather than suppressing them.
    public func connectAppleHealth(employeeId: String) async throws -> HealthConnection {
        guard !isSyncing && !historicalProgress.isRunning else {
            throw AppError.validationFailed("Wait for the active synchronization operation to complete or cancel it before changing connection settings.")
        }
        let subjectId = resolvedSubjectId(for: employeeId)
        let connectionId = resolvedConnectionId(for: employeeId)
        let nowIso = clock.nowIso

        do {
            let observed = try await healthKitService.requestStepCountReadAuthorization()
            let existing = try await connectionRepository.fetchHealthConnection(employeeId: subjectId)
            var updated = existing ?? HealthConnection(
                id: connectionId,
                employeeId: subjectId,
                provider: .appleHealthKit,
                mobileAppVersion: "0.1.0-scaffold (iOS)",
                osVersion: "iOS 17+",
                associationStatus: .connected,
                observedAccessState: observed,
                syncStatus: .syncPending,
                linkedAt: nowIso,
                lastNativeRetrievalAt: nil,
                lastBackendUploadAt: nil,
                lastBackendValidationAt: nil,
                lastAppRefreshAt: nowIso,
                pendingLocalBatchCount: pendingBatches(for: employeeId).count,
                pendingBackendValidationDays: 0
            )
            updated.associationStatus = .connected
            updated.observedAccessState = observed
            updated.linkedAt = updated.linkedAt ?? nowIso
            updated.lastAppRefreshAt = nowIso
            updated.syncStatus = .syncPending
            let saved = try await connectionRepository.updateHealthConnection(updated)

            lastSyncFeedback = syncMode == .demonstration
                ? "Apple Health authorization flow simulated (demonstration mode). Run Sync Now to retrieve synthetic activity."
                : "Apple Health authorization prompt completed (local diagnostic mode). iOS does not disclose definitive read grants until activity is queried."
            lastSyncError = nil
            return saved
        } catch {
            lastSyncError = error.localizedDescription
            throw error
        }
    }

    // MARK: - Incremental / Manual Synchronization

    /// Executes a serialized manual or foreground incremental sync with scope-isolated checkpoints,
    /// deterministic stable batch identifiers, and recoverable pending-batch retention.
    /// Committed checkpoint advances ONLY after acknowledgment succeeds.
    @discardableResult
    public func performSyncNow(employeeId: String, mode: SyncRun.Mode = .manual) async -> SyncRun? {
        guard activeOperationToken == nil else {
            lastSyncError = "A synchronization operation is already in progress."
            return nil
        }

        let opToken = UUID()
        activeOperationToken = opToken
        isSyncing = true
        lastSyncError = nil

        let task = Task<SyncRun?, Never> { @MainActor [weak self] in
            guard let self else { return nil }
            defer {
                if self.activeOperationToken == opToken {
                    self.activeOperationToken = nil
                    self.activeSyncTask = nil
                    self.isSyncing = false
                }
            }
            return await self.executeIncrementalSync(employeeId: employeeId, mode: mode, opToken: opToken)
        }
        activeSyncTask = task
        return await task.value
    }

    private func executeIncrementalSync(
        employeeId: String,
        mode: SyncRun.Mode,
        opToken: UUID
    ) async -> SyncRun? {
        let currentScope = scope(for: employeeId)
        let startedDate = clock.now
        let startedIso = clock.isoString(for: startedDate)
        let startDate = clock.today.addingDays(-2)
        let endDate = clock.today
        let effectiveMode: SyncRun.Mode = syncMode == .nativeDiagnostic ? .diagnosticLocal : mode

        do {
            try Task.checkCancellation()
            let existingCheckpoint = checkpoint(for: currentScope)
            let queryResult = try await healthKitService.fetchIncrementalStepChanges(
                employeeId: currentScope.subjectId,
                anchorData: existingCheckpoint?.opaqueAnchorData,
                timeZone: clock.timeZone
            )

            guard activeOperationToken == opToken, !Task.isCancelled else {
                return nil
            }

            let retrievedIso = clock.isoString(for: queryResult.retrievedAt)
            let seq = (nextIncrementalSequenceByScope[currentScope] ?? 0) + 1
            nextIncrementalSequenceByScope[currentScope] = seq
            let stableBatchKey = "INC::\(currentScope.subjectId)::\(currentScope.syncMode.rawValue)::\(startDate.isoString)::\(endDate.isoString)::\(seq)"

            // In demonstration mode, offline simulation queues the complete payload locally without advancing checkpoint
            if syncMode == .demonstration && isOfflineSimulationEnabled {
                let pending = LocalPendingActivityBatch(
                    id: stableBatchKey,
                    scope: currentScope,
                    batchKey: stableBatchKey,
                    rangeStart: startDate,
                    rangeEnd: endDate,
                    records: queryResult.records,
                    deletedSampleUUIDs: queryResult.deletedSampleUUIDs,
                    proposedAnchorData: queryResult.newAnchorData,
                    createdAt: clock.now,
                    retryCount: 0,
                    nextRetryAt: clock.now.addingTimeInterval(300),
                    state: .queuedOffline
                )
                pendingBatchesByScope[currentScope, default: []].append(pending)
                if var conn = try await connectionRepository.fetchHealthConnection(employeeId: currentScope.subjectId) {
                    conn.lastNativeRetrievalAt = retrievedIso
                    conn.lastAppRefreshAt = clock.nowIso
                    conn.pendingLocalBatchCount = pendingBatches(for: employeeId).count
                    conn.syncStatus = .syncPending
                    _ = try await connectionRepository.updateHealthConnection(conn)
                }
                lastSyncError = "Network offline (simulated). Retained \(queryResult.records.count) record(s) in memory for retry (batch \(stableBatchKey)). Checkpoint was not advanced."
                return nil
            }

            let ack = try await uploadRepository.uploadBatch(
                scope: currentScope,
                batchKey: stableBatchKey,
                records: queryResult.records,
                deletedSampleUUIDs: queryResult.deletedSampleUUIDs
            )

            guard activeOperationToken == opToken, !Task.isCancelled else {
                return nil
            }

            // Advance scope-isolated checkpoint ONLY after processing/acknowledgment succeeds
            checkpointsByScope[currentScope] = LocalSyncCheckpoint(
                scope: currentScope,
                opaqueAnchorData: queryResult.newAnchorData,
                baselineDate: endDate,
                updatedAt: clock.now
            )

            let completedIso = clock.nowIso
            let run = SyncRun(
                id: "SYNC-\(currentScope.subjectId)-\(seq)",
                connectionId: currentScope.connectionId,
                employeeId: currentScope.subjectId,
                mode: effectiveMode,
                requestedStart: startDate,
                requestedEnd: endDate,
                status: .succeeded,
                startedAt: startedIso,
                nativeRetrievedAt: retrievedIso,
                localProcessedAt: ack.localProcessedAt,
                backendAcknowledgedAt: ack.backendAcknowledgedAt,
                backendValidatedAt: ack.backendValidatedAt,
                completedAt: completedIso,
                retrievedCount: queryResult.records.count,
                acceptedCount: ack.acceptedCount,
                rejectedManualCount: ack.rejectedManualCount,
                errorCode: nil,
                isSyntheticDemoRun: queryResult.isSynthetic
            )
            try await syncRepository.recordSyncRun(run)
            try await syncRepository.resolveSyncIssues(employeeId: currentScope.subjectId)

            if var conn = try await connectionRepository.fetchHealthConnection(employeeId: currentScope.subjectId) {
                conn.observedAccessState = queryResult.observedState
                conn.lastNativeRetrievalAt = retrievedIso
                conn.lastBackendUploadAt = ack.backendAcknowledgedAt
                conn.lastBackendValidationAt = ack.backendValidatedAt
                conn.lastAppRefreshAt = completedIso
                conn.pendingLocalBatchCount = pendingBatches(for: employeeId).count
                conn.syncStatus = syncMode == .nativeDiagnostic ? .activityReceived : .recentlySynced
                _ = try await connectionRepository.updateHealthConnection(conn)
            }

            lastSyncFeedback = syncMode == .demonstration
                ? "Simulated sync complete: \(ack.acceptedCount) record(s) acknowledged."
                : "Local diagnostic query complete: \(queryResult.records.count) Apple Health sample(s) inspected locally (no backend upload)."
            return run
        } catch is CancellationError {
            if activeOperationToken == opToken {
                lastSyncError = "Synchronization cancelled."
            }
            return nil
        } catch {
            guard activeOperationToken == opToken else { return nil }
            let failedRun = SyncRun(
                id: "SYNC-ERR-\(currentScope.subjectId)-\(UUID().uuidString.prefix(6))",
                connectionId: currentScope.connectionId,
                employeeId: currentScope.subjectId,
                mode: effectiveMode,
                requestedStart: startDate,
                requestedEnd: endDate,
                status: .failed,
                startedAt: startedIso,
                nativeRetrievedAt: nil,
                localProcessedAt: nil,
                backendAcknowledgedAt: nil,
                backendValidatedAt: nil,
                completedAt: clock.nowIso,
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

    // MARK: - Pending Batch Retry (Idempotent Replay)

    /// Replays retained pending batches for the current scope using their original stable `batchKey`.
    /// Removes ONLY batches that are acknowledged; advances checkpoint ONLY on acknowledgment.
    @discardableResult
    public func retryPendingBatches(employeeId: String) async -> Int {
        guard activeOperationToken == nil else {
            lastSyncError = "Wait for the active synchronization operation to finish before retrying pending batches."
            return 0
        }
        let currentScope = scope(for: employeeId)
        guard var queue = pendingBatchesByScope[currentScope], !queue.isEmpty else {
            return 0
        }

        let opToken = UUID()
        activeOperationToken = opToken
        isSyncing = true
        lastSyncError = nil
        defer {
            if activeOperationToken == opToken {
                activeOperationToken = nil
                isSyncing = false
            }
        }

        var acknowledgedCount = 0
        for index in queue.indices {
            guard activeOperationToken == opToken, !Task.isCancelled else { break }
            guard queue[index].state == .queuedOffline || queue[index].state == .failedRetryable else { continue }

            queue[index].state = .retrying
            queue[index].retryCount += 1
            pendingBatchesByScope[currentScope] = queue

            do {
                if syncMode == .demonstration && isOfflineSimulationEnabled {
                    throw AppError.networkUnavailable
                }
                let batch = queue[index]
                _ = try await uploadRepository.uploadBatch(
                    scope: currentScope,
                    batchKey: batch.batchKey,
                    records: batch.records,
                    deletedSampleUUIDs: batch.deletedSampleUUIDs
                )
                queue[index].state = .acknowledged
                acknowledgedCount += 1

                if let proposedAnchor = batch.proposedAnchorData {
                    checkpointsByScope[currentScope] = LocalSyncCheckpoint(
                        scope: currentScope,
                        opaqueAnchorData: proposedAnchor,
                        baselineDate: batch.rangeEnd,
                        updatedAt: clock.now
                    )
                }
            } catch {
                queue[index].state = .failedRetryable
                queue[index].nextRetryAt = clock.now.addingTimeInterval(Double(queue[index].retryCount) * 300)
                lastSyncError = "Retry failed for batch \(queue[index].batchKey): \(error.localizedDescription)"
            }
            pendingBatchesByScope[currentScope] = queue
        }

        // Remove only acknowledged batches; preserve any still-pending batches
        pendingBatchesByScope[currentScope] = queue.filter { $0.state != .acknowledged }
        if var conn = try? await connectionRepository.fetchHealthConnection(employeeId: currentScope.subjectId) {
            conn.pendingLocalBatchCount = pendingBatches(for: employeeId).count
            if conn.pendingLocalBatchCount == 0 {
                conn.syncStatus = syncMode == .nativeDiagnostic ? .activityReceived : .recentlySynced
                conn.lastBackendUploadAt = syncMode == .demonstration ? clock.nowIso : nil
            }
            _ = try? await connectionRepository.updateHealthConnection(conn)
        }
        if acknowledgedCount > 0 {
            lastSyncFeedback = "Replayed \(acknowledgedCount) pending batch(es) successfully."
        }
        return acknowledgedCount
    }

    // MARK: - Bounded Historical Synchronization (Genuine Cancellation & Date Validation)

    /// Computes validated, non-overlapping inclusive date chunks for a requested historical range.
    /// Rejects invalid, future, or reversed ranges and handles short lookbacks (e.g., 1..7 days) safely.
    public static func buildValidatedHistoricalChunks(
        startDate: DateOnly,
        endDate: DateOnly,
        maxEvaluationDate: DateOnly,
        maxLookbackDays: Int = 365,
        preferredChunkCount: Int = 4
    ) throws -> [(start: DateOnly, end: DateOnly)] {
        guard startDate <= endDate else {
            throw AppError.validationFailed("Historical start date must be on or before end date.")
        }
        guard endDate <= maxEvaluationDate else {
            throw AppError.validationFailed("Historical end date cannot be in the future.")
        }
        let totalDays = DateOnly.daysBetweenInclusive(startDate, endDate)
        guard totalDays >= 1, totalDays <= maxLookbackDays else {
            throw AppError.validationFailed("Historical lookback must be between 1 and \(maxLookbackDays) days.")
        }

        let chunkCount = max(1, min(preferredChunkCount, totalDays))
        var chunks: [(DateOnly, DateOnly)] = []
        let baseSize = totalDays / chunkCount
        let remainder = totalDays % chunkCount
        var cursor = startDate

        for idx in 0..<chunkCount {
            let daysInChunk = baseSize + (idx < remainder ? 1 : 0)
            let chunkEnd = cursor.addingDays(daysInChunk - 1)
            chunks.append((cursor, min(endDate, chunkEnd)))
            cursor = chunkEnd.addingDays(1)
        }
        return chunks
    }

    /// Executes bounded historical activity retrieval (default 365 days) with genuine Task retention,
    /// cooperative + native query cancellation, and operation-token stale-write protection.
    public func runHistoricalRecovery(employeeId: String, lookbackDays: Int = 365) async {
        let endDate = clock.today
        guard lookbackDays >= 1 && lookbackDays <= 365 else {
            historicalProgress = HistoricalSyncProgress(
                phase: .failed,
                requestedStart: endDate,
                requestedEnd: endDate,
                completedChunks: 0,
                totalChunks: 0,
                retrievedSamples: 0,
                pendingProcessingSamples: 0,
                acknowledgedSamples: 0,
                statusMessage: "Invalid historical lookback period.",
                errorMessage: "Lookback duration must be between 1 and 365 days."
            )
            return
        }
        let startDate = endDate.addingDays(-(lookbackDays - 1))
        await runHistoricalRecovery(employeeId: employeeId, from: startDate, to: endDate)
    }

    public func runHistoricalRecovery(employeeId: String, from startDate: DateOnly, to endDate: DateOnly) async {
        guard activeOperationToken == nil else {
            historicalProgress.errorMessage = "Another synchronization operation is already running."
            return
        }

        let chunks: [(start: DateOnly, end: DateOnly)]
        do {
            chunks = try Self.buildValidatedHistoricalChunks(
                startDate: startDate,
                endDate: endDate,
                maxEvaluationDate: clock.today
            )
        } catch {
            historicalProgress = HistoricalSyncProgress(
                phase: .failed,
                requestedStart: startDate,
                requestedEnd: endDate,
                completedChunks: 0,
                totalChunks: 0,
                retrievedSamples: 0,
                pendingProcessingSamples: 0,
                acknowledgedSamples: 0,
                statusMessage: "Invalid historical date range.",
                errorMessage: error.localizedDescription
            )
            return
        }

        let opToken = UUID()
        activeOperationToken = opToken
        isSyncing = true

        historicalProgress = HistoricalSyncProgress(
            phase: .running,
            requestedStart: startDate,
            requestedEnd: endDate,
            completedChunks: 0,
            totalChunks: chunks.count,
            retrievedSamples: 0,
            pendingProcessingSamples: 0,
            acknowledgedSamples: 0,
            statusMessage: "Starting historical activity retrieval (\(startDate.formattedShortMonthDay()) – \(endDate.formattedShortMonthDay()))...",
            errorMessage: nil
        )

        let task = Task<Void, Never> { @MainActor [weak self] in
            guard let self else { return }
            defer {
                if self.activeOperationToken == opToken {
                    self.activeOperationToken = nil
                    self.activeHistoricalTask = nil
                    self.isSyncing = false
                }
            }
            await self.executeHistoricalRecovery(
                employeeId: employeeId,
                startDate: startDate,
                endDate: endDate,
                chunks: chunks,
                opToken: opToken
            )
        }
        activeHistoricalTask = task
        await task.value
    }

    private func executeHistoricalRecovery(
        employeeId: String,
        startDate: DateOnly,
        endDate: DateOnly,
        chunks: [(start: DateOnly, end: DateOnly)],
        opToken: UUID
    ) async {
        let currentScope = scope(for: employeeId)
        let startedIso = clock.nowIso
        var totalRetrieved = 0
        var totalPending = 0
        var totalAcknowledged = 0
        var lastNativeRetrievedIso: String? = nil

        for (index, chunk) in chunks.enumerated() {
            if Task.isCancelled || activeOperationToken != opToken {
                if activeOperationToken == opToken {
                    historicalProgress.phase = .cancelled
                    historicalProgress.statusMessage = "Historical retrieval cancelled after \(index) of \(chunks.count) window(s)."
                }
                return
            }

            let stableChunkBatchKey = "HIST::\(currentScope.subjectId)::\(currentScope.syncMode.rawValue)::\(startDate.isoString)_\(endDate.isoString)::\(chunk.start.isoString)_\(chunk.end.isoString)"

            do {
                let result = try await healthKitService.fetchStepSamples(
                    employeeId: currentScope.subjectId,
                    from: chunk.start,
                    to: chunk.end,
                    timeZone: clock.timeZone
                )
                guard !Task.isCancelled && activeOperationToken == opToken else { return }

                lastNativeRetrievedIso = clock.isoString(for: result.retrievedAt)
                totalRetrieved += result.records.count

                if syncMode == .demonstration && isOfflineSimulationEnabled {
                    let pending = LocalPendingActivityBatch(
                        id: stableChunkBatchKey,
                        scope: currentScope,
                        batchKey: stableChunkBatchKey,
                        rangeStart: chunk.start,
                        rangeEnd: chunk.end,
                        records: result.records,
                        deletedSampleUUIDs: [],
                        proposedAnchorData: nil,
                        createdAt: clock.now,
                        retryCount: 0,
                        nextRetryAt: clock.now.addingTimeInterval(300),
                        state: .queuedOffline
                    )
                    pendingBatchesByScope[currentScope, default: []].append(pending)
                    totalPending += result.records.count
                } else {
                    let ack = try await uploadRepository.uploadBatch(
                        scope: currentScope,
                        batchKey: stableChunkBatchKey,
                        records: result.records,
                        deletedSampleUUIDs: []
                    )
                    guard !Task.isCancelled && activeOperationToken == opToken else { return }
                    totalAcknowledged += ack.acceptedCount
                }

                historicalProgress.completedChunks = index + 1
                historicalProgress.retrievedSamples = totalRetrieved
                historicalProgress.pendingProcessingSamples = totalPending
                historicalProgress.acknowledgedSamples = totalAcknowledged
                historicalProgress.statusMessage = "Processed window \(index + 1) of \(chunks.count) (\(chunk.start.formattedShortMonthDay()) – \(chunk.end.formattedShortMonthDay()))."
            } catch is CancellationError {
                if activeOperationToken == opToken {
                    historicalProgress.phase = .cancelled
                    historicalProgress.statusMessage = "Historical retrieval cancelled after \(index) of \(chunks.count) window(s)."
                }
                return
            } catch {
                if activeOperationToken == opToken {
                    historicalProgress.phase = index > 0 ? .partial : .failed
                    historicalProgress.errorMessage = error.localizedDescription
                    historicalProgress.statusMessage = "Historical retrieval interrupted after \(index) of \(chunks.count) window(s)."
                }
                return
            }
        }

        guard !Task.isCancelled && activeOperationToken == opToken else { return }

        let completedIso = clock.nowIso
        let isOfflinePartial = (syncMode == .demonstration && isOfflineSimulationEnabled)
        let run = SyncRun(
            id: "SYNC-HIST-\(currentScope.subjectId)-\(startDate.isoString)-\(endDate.isoString)",
            connectionId: currentScope.connectionId,
            employeeId: currentScope.subjectId,
            mode: syncMode == .nativeDiagnostic ? .diagnosticLocal : .recovery,
            requestedStart: startDate,
            requestedEnd: endDate,
            status: isOfflinePartial ? .partial : .succeeded,
            startedAt: startedIso,
            nativeRetrievedAt: lastNativeRetrievedIso,
            localProcessedAt: completedIso,
            backendAcknowledgedAt: (syncMode == .demonstration && !isOfflinePartial) ? completedIso : nil,
            backendValidatedAt: (syncMode == .demonstration && !isOfflinePartial) ? completedIso : nil,
            completedAt: completedIso,
            retrievedCount: totalRetrieved,
            acceptedCount: totalAcknowledged,
            rejectedManualCount: 0,
            errorCode: isOfflinePartial ? "OFFLINE_QUEUED" : nil,
            isSyntheticDemoRun: healthKitService.isSyntheticAdapter
        )
        try? await syncRepository.recordSyncRun(run)

        historicalProgress.phase = isOfflinePartial ? .partial : .completed
        historicalProgress.statusMessage = isOfflinePartial
            ? "Retrieved \(totalRetrieved) sample(s); \(totalPending) retained locally pending retry."
            : (syncMode == .nativeDiagnostic
                ? "Completed local diagnostic historical inspection (\(totalRetrieved) sample(s) observed across requested range; availability depends on device HealthKit history)."
                : "Completed historical retrieval (\(totalRetrieved) retrieved, \(totalAcknowledged) accepted).")
    }

    public func cancelHistoricalRecovery() {
        activeHistoricalTask?.cancel()
        activeHistoricalTask = nil
        if historicalProgress.isRunning {
            historicalProgress.phase = .cancelled
            historicalProgress.statusMessage = "Historical synchronization cancelled after \(historicalProgress.completedChunks) of \(historicalProgress.totalChunks) window(s)."
        }
        activeOperationToken = nil
        isSyncing = false
    }
}
