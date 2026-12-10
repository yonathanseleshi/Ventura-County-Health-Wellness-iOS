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
    /// preserving provenance metadata including `HKMetadataKeyWasUserEntered`.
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

        let rangeStart = startDate.startOfDay(in: timeZone)
        let rangeEnd = endDate.addingDays(1).startOfDay(in: timeZone)
        let predicate = HKQuery.predicateForSamples(withStart: rangeStart, end: rangeEnd, options: .strictStartDate)
        let sortDescriptor = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: true)

        let samples: [HKQuantitySample] = try await withCheckedThrowingContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: stepType,
                predicate: predicate,
                limit: HKObjectQueryNoLimit,
                sortDescriptors: [sortDescriptor]
            ) { _, results, error in
                if let error {
                    continuation.resume(throwing: AppError.healthKitRetrievalFailed(error.localizedDescription))
                    return
                }
                let quantitySamples = (results as? [HKQuantitySample]) ?? []
                continuation.resume(returning: quantitySamples)
            }
            healthStore.execute(query)
        }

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

    /// Incremental retrieval using `HKAnchoredObjectQuery` to observe added and deleted step samples.
    public func fetchIncrementalStepChanges(
        employeeId: String,
        anchorData: Data?,
        timeZone: TimeZone
    ) async throws -> HealthStepQueryResult {
        guard HKHealthStore.isHealthDataAvailable(),
              let stepType = HKObjectType.quantityType(forIdentifier: .stepCount) else {
            throw AppError.healthKitUnavailable
        }

        let existingAnchor: HKQueryAnchor?
        if let anchorData {
            existingAnchor = try? NSKeyedUnarchiver.unarchivedObject(ofClass: HKQueryAnchor.self, from: anchorData)
        } else {
            existingAnchor = nil
        }

        let (addedSamples, deletedObjects, newAnchor): ([HKQuantitySample], [HKDeletedObject], HKQueryAnchor?) =
            try await withCheckedThrowingContinuation { continuation in
                let query = HKAnchoredObjectQuery(
                    type: stepType,
                    predicate: nil,
                    anchor: existingAnchor,
                    limit: HKObjectQueryNoLimit
                ) { _, samples, deleted, anchor, error in
                    if let error {
                        continuation.resume(throwing: AppError.healthKitRetrievalFailed(error.localizedDescription))
                        return
                    }
                    let qty = (samples as? [HKQuantitySample]) ?? []
                    continuation.resume(returning: (qty, deleted ?? [], anchor))
                }
                healthStore.execute(query)
            }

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
            queriedStartDate: today.addingDays(-365),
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

    private func mapSample(_ sample: HKQuantitySample, employeeId: String, retrievedAt: Date) -> ActivityRecord {
        let count = Int(sample.quantity.doubleValue(for: HKUnit.count()).rounded())
        let wasUserEntered = sample.metadata?[HKMetadataKeyWasUserEntered] as? Bool
        let bundleId = sample.sourceRevision.source.bundleIdentifier
        let isAppleAutomatic = bundleId.hasPrefix("com.apple.health")
        let provenance = ActivityIncentiveRules.classifyProvenance(
            wasUserEntered: wasUserEntered,
            isKnownAutomaticSource: isAppleAutomatic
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
