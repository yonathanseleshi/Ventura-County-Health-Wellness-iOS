import Foundation
import Observation

/// Centralized application dependency container injected via SwiftUI environment.
///
/// Establishes two strictly separated development modes:
/// - Demonstration Mode: Synthetic employee identities, `MockHealthKitService`,
///   `SimulatedApplicationClock`, `MockHealthActivityUploadRepository`, and `MockWellnessRepositories`.
/// - Native HealthKit Diagnostic Mode (Debug only): `NativeHealthKitService`,
///   `SystemApplicationClock`, isolated diagnostic identity (`DIAG-LOCAL-DEVICE`),
///   and ephemeral `LocalDiagnosticHealthStore` with ZERO mutation of synthetic employee data
///   and ZERO external uploads.
@MainActor
@Observable
public final class AppContainer {
    public let configuration: AppConfiguration
    public let clock: ApplicationClock
    public let diagnosticClock: ApplicationClock
    public let featureAvailability: FeatureAvailability
    public let store: MockWellnessStore
    public let httpClient: HTTPClientProtocol
    public let secureTokenStore: SecureTokenStore

    // Demonstration Repositories
    public let authRepository: DemoAuthenticationRepository
    public let employeeRepository: EmployeeRepository
    public let profileRepository: UserProfileRepository
    public let activityRepository: ActivityRepository
    public let personalGoalRepository: PersonalGoalRepository
    public let healthConnectionRepository: HealthConnectionRepository
    public let healthSyncRepository: HealthSyncRepository
    public let programRepository: WellnessProgramRepository
    public let incentiveRepository: IncentiveRepository
    public let notificationRepository: NotificationRepository
    public let announcementRepository: AnnouncementRepository
    public let preferencesRepository: UserPreferencesRepository

    // Isolated Native HealthKit Diagnostic Store (ephemeral, local-only)
    public let diagnosticHealthStore: LocalDiagnosticHealthStore

    // HealthKit Adapters & Coordinators (strictly separated per mode)
    public let mockHealthKitService: MockHealthKitService
    public let nativeHealthKitService: NativeHealthKitService
    public let mockUploadRepository: MockHealthActivityUploadRepository
    public let demoSyncCoordinator: HealthSyncCoordinator
    public let diagnosticSyncCoordinator: HealthSyncCoordinator

    public private(set) var isNativeHealthKitDevMode: Bool = false

    public init(
        configuration: AppConfiguration = .current,
        clock: ApplicationClock? = nil,
        diagnosticClock: ApplicationClock = SystemApplicationClock(),
        featureAvailability: FeatureAvailability = .initialReleaseDefault,
        mockHealthKitService: MockHealthKitService? = nil,
        nativeHealthKitService: NativeHealthKitService? = nil
    ) {
        let resolvedDemoClock = clock ?? SimulatedApplicationClock(simulatedDate: configuration.simulatedBaselineDate)
        self.configuration = configuration
        self.clock = resolvedDemoClock
        self.diagnosticClock = diagnosticClock
        self.featureAvailability = featureAvailability

        let store = MockWellnessStore(clock: resolvedDemoClock)
        self.store = store
        self.httpClient = URLSessionHTTPClient()
        self.secureTokenStore = KeychainSecureStorage()

        let repos = MockWellnessRepositories(store: store, configuration: configuration)
        self.authRepository = repos
        self.employeeRepository = repos
        self.profileRepository = repos
        self.activityRepository = repos
        self.personalGoalRepository = repos
        self.healthConnectionRepository = repos
        self.healthSyncRepository = repos
        self.programRepository = repos
        self.incentiveRepository = repos
        self.notificationRepository = repos
        self.announcementRepository = repos
        self.preferencesRepository = repos

        let diagStore = LocalDiagnosticHealthStore(clock: diagnosticClock)
        self.diagnosticHealthStore = diagStore

        let mockHK = mockHealthKitService ?? MockHealthKitService(clock: resolvedDemoClock)
        let nativeHK = nativeHealthKitService ?? NativeHealthKitService(clock: diagnosticClock)
        let mockUpload = MockHealthActivityUploadRepository(clock: resolvedDemoClock)

        self.mockHealthKitService = mockHK
        self.nativeHealthKitService = nativeHK
        self.mockUploadRepository = mockUpload

        self.demoSyncCoordinator = HealthSyncCoordinator(
            syncMode: .demonstration,
            installationId: "INST-DEMO-PROTOTYPE",
            healthKitService: mockHK,
            uploadRepository: mockUpload,
            connectionRepository: repos,
            syncRepository: repos,
            clock: resolvedDemoClock
        )
        self.diagnosticSyncCoordinator = HealthSyncCoordinator(
            syncMode: .nativeDiagnostic,
            installationId: "INST-NATIVE-DIAGNOSTIC",
            healthKitService: nativeHK,
            uploadRepository: diagStore,
            connectionRepository: diagStore,
            syncRepository: diagStore,
            clock: diagnosticClock
        )
    }

    /// Active synchronization coordinator for the current mode.
    public var syncCoordinator: HealthSyncCoordinator {
        isNativeHealthKitDevMode ? diagnosticSyncCoordinator : demoSyncCoordinator
    }

    /// Active connection repository (demo store vs. isolated local diagnostic store).
    public var activeHealthConnectionRepository: HealthConnectionRepository {
        isNativeHealthKitDevMode ? diagnosticHealthStore : healthConnectionRepository
    }

    /// Active sync history/coverage repository (demo store vs. isolated local diagnostic store).
    public var activeHealthSyncRepository: HealthSyncRepository {
        isNativeHealthKitDevMode ? diagnosticHealthStore : healthSyncRepository
    }

    /// Switches between Demonstration Mode and isolated Native HealthKit Diagnostic Mode (Debug only).
    /// Cancels in-flight operations and clears transient state so anchors, pending batches,
    /// and feedback are never shared across modes.
    public func setNativeHealthKitDevMode(_ enabled: Bool) {
        guard configuration.isNativeHealthKitDevModeAvailable else { return }
        guard enabled != isNativeHealthKitDevMode else { return }

        demoSyncCoordinator.cancelAndResetTransientState(reason: nil, clearScopedState: false)
        diagnosticSyncCoordinator.cancelAndResetTransientState(reason: nil, clearScopedState: true)
        isNativeHealthKitDevMode = enabled
    }

    /// Cancels active synchronization operations and clears transient feedback/errors across both
    /// coordinators during authentication lifecycle transitions (sign-out, persona switch, expiration).
    public func cancelAndClearSyncStateForSessionChange(clearScopedState: Bool = false) {
        demoSyncCoordinator.cancelAndResetTransientState(reason: nil, clearScopedState: clearScopedState)
        diagnosticSyncCoordinator.cancelAndResetTransientState(reason: nil, clearScopedState: true)
    }

    public func resetDemonstrationData() async {
        cancelAndClearSyncStateForSessionChange(clearScopedState: true)
        await mockUploadRepository.resetAcknowledgedBatches()
        await diagnosticHealthStore.reset()
        await store.resetDemoData()
    }
}
