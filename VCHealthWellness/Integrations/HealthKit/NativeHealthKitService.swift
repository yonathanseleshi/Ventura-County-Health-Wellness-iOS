import Foundation
import HealthKit

/// Genuine native Apple HealthKit service adapter (read-only `HKQuantityType(.stepCount)`).
///
/// IMPORTANT:
/// - Isolated from the synthetic demonstration dataset and never transmits real health
///   samples to external services in this initial scaffold.
/// - Requires compilation in Xcode and validation on a physical iPhone with the County
///   Apple Developer Team and HealthKit capability enabled.
/// - Background delivery (`HKObserverQuery` / `enableBackgroundDelivery`) is declared
///   as an architectural boundary only and remains unverified until physical-device testing.
public final class NativeHealthKitService: HealthKitServiceProtocol, @unchecked Sendable {
    public let isSyntheticAdapter: Bool = false

    private let healthStore: HKHealthStore
    private let clock: ApplicationClock

    public init(
        healthStore: HKHealthStore = HKHealthStore(),
        clock: ApplicationClock = SystemApplicationClock()
    ) {
        self.healthStore = healthStore
        self.clock = clock
    }

    public func isHealthDataAvailable() -> Bool {
        HKHealthStore.isHealthDataAvailable()
    }

    /// Requests read-only authorization for `HKQuantityType(.stepCount)`.
    /// Does NOT request write/share access or any unrelated HealthKit categories.
    public func requestStepCountReadAuthorization() async throws -> ObservedHealthAccessState {
        guard HKHealthStore.isHealthDataAvailable() else {
            throw AppError.healthKitUnavailable
        }
        guard let stepType = HKObjectType.quantityType(forIdentifier: .stepCount) else {
            throw AppError.healthKitUnavailable
        }
        let readTypes: Set<HKObjectType> = [stepType]
        try await healthStore.requestAuthorization(toShare: [], read: readTypes)
        // HealthKit privacy rule: completion of requestAuthorization does NOT prove read access was granted.
        return .authorizationRequestCompleted
    }

    /// Queries raw step samples within calendar-day bounds in the program time zone,
    /// preserving provenance metadata including `HKMetadataKeyWasUserEntered` and supporting
    /// genuine Swift concurrency cancellation via `healthStore.stop(query)`.
    public func fetchStepSamples(
        employeeId: String,
        from startDate: DateOnly,
        to endDate: DateOnly,
        timeZone: TimeZone
    ) async throws -> HealthStepQueryResult {
        guard HKHealthStore.isHealthDataAvailable(),
              let stepType = HKObjectType.quantityType(forIdentifier: .stepCount) else {
            throw AppError.healthKitUnavailable
        }
        try Task.checkCancellation()

        let rangeStart = startDate.startOfDay(in: timeZone)
        let rangeEnd = endDate.addingDays(1).startOfDay(in: timeZone)
        let predicate = HKQuery.predicateForSamples(withStart: rangeStart, end: rangeEnd, options: .strictStartDate)
        let sortDescriptor = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: true)

        let queryBox = QueryCancellationBox()
        let samples: [HKQuantitySample] = try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                let query = HKSampleQuery(
                    sampleType: stepType,
                    predicate: predicate,
                    limit: HKObjectQueryNoLimit,
                    sortDescriptors: [sortDescriptor]
                ) { _, results, error in
                    if queryBox.markCompleted() {
                        if let error {
                            continuation.resume(throwing: AppError.healthKitRetrievalFailed(error.localizedDescription))
                            return
                        }
                        let quantitySamples = (results as? [HKQuantitySample]) ?? []
                        continuation.resume(returning: quantitySamples)
                    }
                }
                queryBox.setQuery(query, store: healthStore) {
                    continuation.resume(throwing: CancellationError())
                }
                if !Task.isCancelled {
                    healthStore.execute(query)
                } else {
                    queryBox.cancel()
                }
            }
        } onCancel: {
            queryBox.cancel()
        }

        try Task.checkCancellation()
        let retrievedAt = clock.now
        let mapped = samples.map { mapSample($0, employeeId: employeeId, retrievedAt: retrievedAt) }
        return HealthStepQueryResult(
            records: mapped,
            deletedSampleUUIDs: [],
            newAnchorData: nil,
            observedState: mapped.isEmpty ? .noActivityReturned : .activityReceived,
            queriedStartDate: startDate,
            queriedEndDate: endDate,
            retrievedAt: retrievedAt,
            isSynthetic: false
        )
    }

    /// Incremental retrieval using `HKAnchoredObjectQuery` to observe added and deleted step samples,
    /// with task-cancellation support via `healthStore.stop(query)`.
    public func fetchIncrementalStepChanges(
        employeeId: String,
        anchorData: Data?,
        timeZone: TimeZone
    ) async throws -> HealthStepQueryResult {
        guard HKHealthStore.isHealthDataAvailable(),
              let stepType = HKObjectType.quantityType(forIdentifier: .stepCount) else {
            throw AppError.healthKitUnavailable
        }
        try Task.checkCancellation()

        let existingAnchor: HKQueryAnchor?
        if let anchorData {
            existingAnchor = try? NSKeyedUnarchiver.unarchivedObject(ofClass: HKQueryAnchor.self, from: anchorData)
        } else {
            existingAnchor = nil
        }

        let queryBox = QueryCancellationBox()
        let (addedSamples, deletedObjects, newAnchor): ([HKQuantitySample], [HKDeletedObject], HKQueryAnchor?) =
            try await withTaskCancellationHandler {
                try await withCheckedThrowingContinuation { continuation in
                    let query = HKAnchoredObjectQuery(
                        type: stepType,
                        predicate: nil,
                        anchor: existingAnchor,
                        limit: HKObjectQueryNoLimit
                    ) { _, samples, deleted, anchor, error in
                        if queryBox.markCompleted() {
                            if let error {
                                continuation.resume(throwing: AppError.healthKitRetrievalFailed(error.localizedDescription))
                                return
                            }
                            let qty = (samples as? [HKQuantitySample]) ?? []
                            continuation.resume(returning: (qty, deleted ?? [], anchor))
                        }
                    }
                    queryBox.setQuery(query, store: healthStore) {
                        continuation.resume(throwing: CancellationError())
                    }
                    if !Task.isCancelled {
                        healthStore.execute(query)
                    } else {
                        queryBox.cancel()
                    }
                }
            } onCancel: {
                queryBox.cancel()
            }

        try Task.checkCancellation()
        let archivedAnchor = newAnchor.flatMap {
            try? NSKeyedArchiver.archivedData(withRootObject: $0, requiringSecureCoding: true)
        }
        let retrievedAt = clock.now
        let mapped = addedSamples.map { mapSample($0, employeeId: employeeId, retrievedAt: retrievedAt) }
        let deletedIds = deletedObjects.map { $0.uuid.uuidString }
        let today = clock.today

        return HealthStepQueryResult(
            records: mapped,
            deletedSampleUUIDs: deletedIds,
            newAnchorData: archivedAnchor,
            observedState: mapped.isEmpty ? .noActivityReturned : .activityReceived,
            queriedStartDate: today.addingDays(-364),
            queriedEndDate: today,
            retrievedAt: retrievedAt,
            isSynthetic: false
        )
    }

    /// Architectural boundary for future HealthKit background observer registration.
    /// Background execution is best-effort and controlled by iOS; requires physical-device validation.
    public func registerBackgroundObserverBoundary(
        onUpdate: @escaping @Sendable () -> Void
    ) {
        guard HKHealthStore.isHealthDataAvailable(),
              let stepType = HKObjectType.quantityType(forIdentifier: .stepCount) else {
            return
        }
        let query = HKObserverQuery(sampleType: stepType, predicate: nil) { _, completionHandler, error in
            if error == nil {
                onUpdate()
            }
            // iOS requires calling completionHandler promptly after background wake-up.
            completionHandler()
        }
        healthStore.execute(query)
    }

    // MARK: - Provenance Mapping

    /// Preserves `HKMetadataKeyWasUserEntered` without treating a bundle identifier prefix as
    /// definitive proof of County-eligible automatic activity. Final source eligibility policy
    /// belongs to the production backend.
    private func mapSample(_ sample: HKQuantitySample, employeeId: String, retrievedAt: Date) -> ActivityRecord {
        let count = Int(sample.quantity.doubleValue(for: HKUnit.count()).rounded())
        let wasUserEntered = sample.metadata?[HKMetadataKeyWasUserEntered] as? Bool
        let bundleId = sample.sourceRevision.source.bundleIdentifier
        let provenance = ActivityIncentiveRules.classifyProvenance(
            wasUserEntered: wasUserEntered,
            isKnownAutomaticSource: false
        )
        return ActivityRecord(
            id: "HK-\(sample.uuid.uuidString)",
            healthKitSampleUUID: sample.uuid.uuidString,
            employeeId: employeeId,
            activityTypeCode: "steps",
            stepCount: count,
            startDate: sample.startDate,
            endDate: sample.endDate,
            sourceBundleIdentifier: bundleId,
            sourceDisplayName: sample.sourceRevision.source.name,
            sourceVersion: sample.sourceRevision.version,
            deviceModel: sample.device?.model,
            wasUserEntered: wasUserEntered,
            provenance: provenance,
            retrievedAt: retrievedAt
        )
    }
}

/// Thread-safe one-shot cancellation coordinator ensuring a `CheckedContinuation` is resumed
/// exactly once and `HKHealthStore.stop(_:)` is invoked on Swift task cancellation.
private final class QueryCancellationBox: @unchecked Sendable {
    private let lock = NSLock()
    private var completed = false
    private var query: HKQuery?
    private var store: HKHealthStore?
    private var onCancelResume: (() -> Void)?

    func setQuery(_ query: HKQuery, store: HKHealthStore, onCancelResume: @escaping () -> Void) {
        lock.lock()
        self.query = query
        self.store = store
        self.onCancelResume = onCancelResume
        lock.unlock()
    }

    func markCompleted() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        if completed { return false }
        completed = true
        onCancelResume = nil
        return true
    }

    func cancel() {
        lock.lock()
        if completed {
            lock.unlock()
            return
        }
        completed = true
        let q = query
        let s = store
        let resume = onCancelResume
        onCancelResume = nil
        lock.unlock()

        if let q, let s {
            s.stop(q)
        }
        resume?()
    }
}
