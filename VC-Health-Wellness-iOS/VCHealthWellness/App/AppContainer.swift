import Foundation
import Observation

/// Centralized application dependency container injected via SwiftUI environment.
/// Avoids pervasive global singletons and keeps demonstration vs. isolated native
/// HealthKit services cleanly separated.
@MainActor
@Observable
public final class AppContainer {
    public let configuration: AppConfiguration
    public let clock: ApplicationClock
    public let featureAvailability: FeatureAvailability
    public let store: MockWellnessStore
    public let httpClient: HTTPClientProtocol
    public let secureTokenStore: SecureTokenStore

    // Repositories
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

    // HealthKit & Sync
    public let mockHealthKitService: MockHealthKitService
    public let nativeHealthKitService: NativeHealthKitService
    public let uploadRepository: MockHealthActivityUploadRepository
    public private(set) var syncCoordinator: HealthSyncCoordinator
    public private(set) var isNativeHealthKitDevMode: Bool = false

    public init(
        configuration: AppConfiguration = .current,
        clock: ApplicationClock? = nil,
        featureAvailability: FeatureAvailability = .initialReleaseDefault
    ) {
        let resolvedClock = clock ?? SimulatedApplicationClock(simulatedDate: configuration.simulatedBaselineDate)
        self.configuration = configuration
        self.clock = resolvedClock
        self.featureAvailability = featureAvailability

        let store = MockWellnessStore(clock: resolvedClock)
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

        let mockHK = MockHealthKitService(clock: resolvedClock)
        let nativeHK = NativeHealthKitService(clock: SystemApplicationClock())
        let uploadRepo = MockHealthActivityUploadRepository()
        self.mockHealthKitService = mockHK
        self.nativeHealthKitService = nativeHK
        self.uploadRepository = uploadRepo
        self.syncCoordinator = HealthSyncCoordinator(
            healthKitService: mockHK,
            uploadRepository: uploadRepo,
            connectionRepository: repos,
            syncRepository: repos,
            clock: resolvedClock
        )
    }

    /// Toggles isolated Native HealthKit Development Mode (Debug builds only).
    /// Uses real `HKHealthStore` and `SystemApplicationClock` strictly isolated from synthetic demo fixtures.
    public func setNativeHealthKitDevMode(_ enabled: Bool) {
        guard configuration.isNativeHealthKitDevModeAvailable else { return }
        isNativeHealthKitDevMode = enabled
        let activeHK: HealthKitServiceProtocol = enabled ? nativeHealthKitService : mockHealthKitService
        let activeClock: ApplicationClock = enabled ? SystemApplicationClock() : clock
        syncCoordinator = HealthSyncCoordinator(
            healthKitService: activeHK,
            uploadRepository: uploadRepository,
            connectionRepository: healthConnectionRepository,
            syncRepository: healthSyncRepository,
            clock: activeClock
        )
    }

    public func resetDemonstrationData() async {
        await store.resetDemoData()
    }
}
