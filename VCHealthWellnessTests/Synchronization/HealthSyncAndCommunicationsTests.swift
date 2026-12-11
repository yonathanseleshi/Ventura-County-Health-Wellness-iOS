import XCTest
@testable import VCHealthWellness

/// Injected test double for deterministic availability, delay, cancellation, and error testing
/// without requiring real Apple HealthKit hardware.
private actor StubHealthKitService: HealthKitServiceProtocol {
    nonisolated let isSyntheticAdapter: Bool
    nonisolated let available: Bool
    var artificialDelayNanoseconds: UInt64 = 0
    var fetchedWindows: [(DateOnly, DateOnly)] = []
    var shouldThrowOnFetch: AppError? = nil

    init(isSyntheticAdapter: Bool = false, available: Bool = true) {
        self.isSyntheticAdapter = isSyntheticAdapter
        self.available = available
    }

    func setDelay(_ ns: UInt64) { artificialDelayNanoseconds = ns }
    func setError(_ err: AppError?) { shouldThrowOnFetch = err }
    func getFetchedWindows() -> [(DateOnly, DateOnly)] { fetchedWindows }

    nonisolated func isHealthDataAvailable() -> Bool { available }

    func requestStepCountReadAuthorization() async throws -> ObservedHealthAccessState {
        guard available else { throw AppError.healthKitUnavailable }
        return .authorizationRequestCompleted
    }

    func fetchStepSamples(
        employeeId: String,
        from startDate: DateOnly,
        to endDate: DateOnly,
        timeZone: TimeZone
    ) async throws -> HealthStepQueryResult {
        if artificialDelayNanoseconds > 0 {
            try await Task.sleep(nanoseconds: artificialDelayNanoseconds)
        }
        try Task.checkCancellation()
        if let err = shouldThrowOnFetch { throw err }
        fetchedWindows.append((startDate, endDate))
        let now = Date()
        let rec = ActivityRecord(
            id: "STUB-\(startDate.isoString)",
            healthKitSampleUUID: UUID().uuidString,
            employeeId: employeeId,
            activityTypeCode: "steps",
            stepCount: 5400,
            startDate: startDate.startOfDay(in: timeZone),
            endDate: endDate.startOfDay(in: timeZone),
            sourceBundleIdentifier: "com.apple.health.stub",
            sourceDisplayName: "Stub Watch",
            sourceVersion: "1.0",
            deviceModel: "Apple Watch",
            wasUserEntered: false,
            provenance: .unknownProvenance,
            retrievedAt: now
        )
        return HealthStepQueryResult(
            records: [rec],
            deletedSampleUUIDs: [],
            newAnchorData: Data("anchor-\(endDate.isoString)".utf8),
            observedState: .activityReceived,
            queriedStartDate: startDate,
            queriedEndDate: endDate,
            retrievedAt: now,
            isSynthetic: isSyntheticAdapter
        )
    }

    func fetchIncrementalStepChanges(
        employeeId: String,
        anchorData: Data?,
        timeZone: TimeZone
    ) async throws -> HealthStepQueryResult {
        let today = DateOnly(year: 2027, month: 7, day: 15)!
        return try await fetchStepSamples(employeeId: employeeId, from: today.addingDays(-1), to: today, timeZone: timeZone)
    }
}

@MainActor
final class HealthSyncAndCommunicationsTests: XCTestCase {

    // MARK: - Scope Isolation, Idempotency & Pending Batch Retries

    func testCheckpointsAreStrictlyIsolatedBySynchronizationScopeAndEmployee() async {
        let container = AppContainer(configuration: .demonstration)
        let coordinator = container.demoSyncCoordinator

        let run1 = await coordinator.performSyncNow(employeeId: "EMP-001", mode: .manual)
        XCTAssertEqual(run1?.status, .succeeded)

        let scope1 = coordinator.scope(for: "EMP-001")
        let scope9 = coordinator.scope(for: "EMP-009")
        XCTAssertNotEqual(scope1, scope9)
        XCTAssertNotNil(coordinator.checkpoint(for: scope1))
        XCTAssertNil(coordinator.checkpoint(for: scope9))
    }

    func testOfflineSyncRetainsFullPayloadAndIdempotentRetryAdvancesCheckpoint() async throws {
        let container = AppContainer(configuration: .demonstration)
        let coordinator = container.demoSyncCoordinator
        coordinator.isOfflineSimulationEnabled = true

        let offlineRun = await coordinator.performSyncNow(employeeId: "EMP-001", mode: .manual)
        XCTAssertNil(offlineRun)

        let scope = coordinator.scope(for: "EMP-001")
        XCTAssertNil(coordinator.checkpoint(for: scope), "Checkpoint must NOT advance while offline.")
        let pending = coordinator.pendingBatches(for: "EMP-001")
        XCTAssertEqual(pending.count, 1)
        XCTAssertFalse(pending[0].records.isEmpty, "Pending batch must retain actual records.")
        let originalBatchKey = pending[0].batchKey

        // Simulate online recovery & retry
        coordinator.isOfflineSimulationEnabled = false
        let retried = await coordinator.retryPendingBatches(employeeId: "EMP-001")
        XCTAssertEqual(retried, 1)
        XCTAssertTrue(coordinator.pendingBatches(for: "EMP-001").isEmpty)
        XCTAssertNotNil(coordinator.checkpoint(for: scope), "Checkpoint advances after retry acknowledgment.")

        // Re-submitting the exact same batchKey within the same scope returns idempotent ack
        let duplicateAck = try await container.mockUploadRepository.uploadBatch(
            scope: scope,
            batchKey: originalBatchKey,
            records: pending[0].records,
            deletedSampleUUIDs: []
        )
        XCTAssertTrue(duplicateAck.wasAlreadyAcknowledged)
    }

    func testFailedUploadDoesNotAdvanceCheckpoint() async {
        let container = AppContainer(configuration: .demonstration)
        await container.mockUploadRepository.setSimulateOfflineError(true)
        let coordinator = container.demoSyncCoordinator

        let failedRun = await coordinator.performSyncNow(employeeId: "EMP-001", mode: .manual)
        XCTAssertEqual(failedRun?.status, .failed)
        let scope = coordinator.scope(for: "EMP-001")
        XCTAssertNil(coordinator.checkpoint(for: scope))
        await container.mockUploadRepository.setSimulateOfflineError(false)
    }

    // MARK: - Historical Validation, Short Lookbacks & Genuine Cancellation

    func testHistoricalDateValidationRejectsInvalidAndHandlesShortLookbacks() throws {
        let today = DateOnly(year: 2027, month: 7, day: 15)!

        // Reversed range throws
        XCTAssertThrowsError(
            try HealthSyncCoordinator.buildValidatedHistoricalChunks(
                startDate: today,
                endDate: today.addingDays(-5),
                maxEvaluationDate: today
            )
        )
        // Future end date throws
        XCTAssertThrowsError(
            try HealthSyncCoordinator.buildValidatedHistoricalChunks(
                startDate: today.addingDays(-5),
                endDate: today.addingDays(1),
                maxEvaluationDate: today
            )
        )
        // Over 365 days throws
        XCTAssertThrowsError(
            try HealthSyncCoordinator.buildValidatedHistoricalChunks(
                startDate: today.addingDays(-366),
                endDate: today,
                maxEvaluationDate: today
            )
        )
        // Short 1-day lookback produces 1 valid chunk
        let oneDay = try HealthSyncCoordinator.buildValidatedHistoricalChunks(
            startDate: today,
            endDate: today,
            maxEvaluationDate: today
        )
        XCTAssertEqual(oneDay.count, 1)
        XCTAssertEqual(oneDay[0].start, today)
        XCTAssertEqual(oneDay[0].end, today)

        // Short 2-day lookback produces 2 valid non-overlapping chunks
        let twoDays = try HealthSyncCoordinator.buildValidatedHistoricalChunks(
            startDate: today.addingDays(-1),
            endDate: today,
            maxEvaluationDate: today
        )
        XCTAssertEqual(twoDays.count, 2)
        XCTAssertEqual(twoDays[0].start, today.addingDays(-1))
        XCTAssertEqual(twoDays[1].end, today)
    }

    func testHistoricalCancellationStopsSubsequentChunks() async {
        let clock = SimulatedApplicationClock()
        let stubHK = StubHealthKitService(isSyntheticAdapter: true, available: true)
        await stubHK.setDelay(150_000_000) // 150ms per chunk
        let store = MockWellnessStore(clock: clock)
        let repos = MockWellnessRepositories(store: store, configuration: .demonstration)
        let upload = MockHealthActivityUploadRepository(clock: clock)
        let coordinator = HealthSyncCoordinator(
            syncMode: .demonstration,
            healthKitService: stubHK,
            uploadRepository: upload,
            connectionRepository: repos,
            syncRepository: repos,
            clock: clock
        )

        let runner = Task {
            await coordinator.runHistoricalRecovery(employeeId: "EMP-001", lookbackDays: 365)
        }
        try? await Task.sleep(nanoseconds: 50_000_000)
        coordinator.cancelHistoricalRecovery()
        await runner.value

        XCTAssertEqual(coordinator.historicalProgress.phase, .cancelled)
        let windowsProcessed = await stubHK.getFetchedWindows().count
        XCTAssertLessThan(windowsProcessed, 4, "Cancellation must stop remaining historical windows.")
    }

    // MARK: - Native HealthKit Diagnostic Mode Isolation

    func testNativeDiagnosticModeIsIsolatedFromDemoRepositoriesAndUsesDeviceClock() async throws {
        let demoClock = SimulatedApplicationClock()
        let deviceClock = SystemApplicationClock()
        let unavailableStub = StubHealthKitService(isSyntheticAdapter: false, available: false)
        let availableStub = StubHealthKitService(isSyntheticAdapter: false, available: true)

        let diagStore = LocalDiagnosticHealthStore(clock: deviceClock)
        let diagCoordinatorUnavailable = HealthSyncCoordinator(
            syncMode: .nativeDiagnostic,
            healthKitService: unavailableStub,
            uploadRepository: diagStore,
            connectionRepository: diagStore,
            syncRepository: diagStore,
            clock: deviceClock
        )
        XCTAssertFalse(diagCoordinatorUnavailable.isHealthDataAvailable, "Availability must reflect active adapter.")

        let diagCoordinator = HealthSyncCoordinator(
            syncMode: .nativeDiagnostic,
            healthKitService: availableStub,
            uploadRepository: diagStore,
            connectionRepository: diagStore,
            syncRepository: diagStore,
            clock: deviceClock
        )
        XCTAssertTrue(diagCoordinator.isHealthDataAvailable)

        let container = AppContainer(configuration: .demonstration, clock: demoClock, diagnosticClock: deviceClock)
        let demoRunsBefore = try await container.healthSyncRepository.fetchSyncRuns(employeeId: "EMP-001").count
        let mariaTodayBefore = try await container.activityRepository.fetchDailyActivity(employeeId: "EMP-001", date: demoClock.today)?.eligibleCount

        let diagRun = await diagCoordinator.performSyncNow(employeeId: "EMP-001", mode: .manual)
        XCTAssertEqual(diagRun?.employeeId, LocalDiagnosticHealthStore.diagnosticSubjectId)
        XCTAssertEqual(diagRun?.mode, .diagnosticLocal)
        XCTAssertNil(diagRun?.backendAcknowledgedAt, "Local diagnostic mode must NEVER fabricate backend upload timestamps.")
        XCTAssertNil(diagRun?.backendValidatedAt, "Local diagnostic mode must NEVER fabricate backend validation timestamps.")

        // Verify demo repository and Maria Rivera's synthetic activity were untouched
        let demoRunsAfter = try await container.healthSyncRepository.fetchSyncRuns(employeeId: "EMP-001").count
        let mariaTodayAfter = try await container.activityRepository.fetchDailyActivity(employeeId: "EMP-001", date: demoClock.today)?.eligibleCount
        XCTAssertEqual(demoRunsBefore, demoRunsAfter)
        XCTAssertEqual(mariaTodayBefore, mariaTodayAfter)
    }

    func testModeSwitchingClearsTransientStateAndDoesNotReuseAnchors() async {
        let container = AppContainer(configuration: .demonstration)
        _ = await container.demoSyncCoordinator.performSyncNow(employeeId: "EMP-001", mode: .manual)
        XCTAssertNotNil(container.demoSyncCoordinator.lastSyncFeedback)

        container.setNativeHealthKitDevMode(true)
        XCTAssertTrue(container.isNativeHealthKitDevMode)
        XCTAssertNil(container.syncCoordinator.lastSyncFeedback)
        let diagScope = container.syncCoordinator.scope(for: "EMP-001")
        XCTAssertNil(container.syncCoordinator.checkpoint(for: diagScope))
        XCTAssertEqual(diagScope.subjectId, LocalDiagnosticHealthStore.diagnosticSubjectId)
    }

    // MARK: - Announcements & Notifications

    func testAnnouncementVisibilityBlocksDraftAndRestrictedAgencyAnnouncements() async throws {
        let container = AppContainer(configuration: .demonstration)

        let mariaVisible = try await container.announcementRepository.fetchVisibleAnnouncements(employeeId: "EMP-001")
        XCTAssertFalse(mariaVisible.contains(where: { $0.id == "ANN-004" }))
        XCTAssertFalse(mariaVisible.contains(where: { $0.id == "ANN-005" }))
        XCTAssertTrue(mariaVisible.contains(where: { $0.id == "ANN-001" }))

        do {
            _ = try await container.announcementRepository.fetchAnnouncementDetail(announcementId: "ANN-005", employeeId: "EMP-001")
            XCTFail("Expected unauthorizedResource for restricted agency announcement.")
        } catch let error as AppError {
            XCTAssertEqual(error, .unauthorizedResource)
        }

        let sarahVisible = try await container.announcementRepository.fetchVisibleAnnouncements(employeeId: "EMP-003")
        XCTAssertTrue(sarahVisible.contains(where: { $0.id == "ANN-005" }))
    }

    func testNotificationReadStatesAndUnreadCountsUpdateConsistently() async throws {
        let container = AppContainer(configuration: .demonstration)
        let initialUnread = try await container.notificationRepository.unreadCount(userId: "USR-001")
        XCTAssertEqual(initialUnread, 3)

        try await container.notificationRepository.markAsRead(notificationId: "NOTIF-001", userId: "USR-001")
        let afterOne = try await container.notificationRepository.unreadCount(userId: "USR-001")
        XCTAssertEqual(afterOne, 2)

        try await container.notificationRepository.markAllAsRead(userId: "USR-001")
        let afterAll = try await container.notificationRepository.unreadCount(userId: "USR-001")
        XCTAssertEqual(afterAll, 0)
    }
}
