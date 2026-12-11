import Foundation

/// Authenticated session snapshot returned by `AuthenticationRepository`.
public struct AuthenticatedSession: Equatable, Sendable {
    public let account: UserAccount
    public let employee: Employee
    public let profile: UserProfile
    public let roles: [RoleCode]
    public let onboarding: OnboardingProgress
}

// MARK: - 1. AuthenticationRepository

public protocol AuthenticationRepository: Sendable {
    func signOut() async
    func restoreSession() async -> AuthenticatedSession?
    func fetchOnboardingProgress(userId: String) async throws -> OnboardingProgress
    func updateOnboardingProgress(_ progress: OnboardingProgress) async throws -> OnboardingProgress
}

/// Development-only persona authentication boundary kept strictly separate
/// from production VC Auth API + Duo MFA contracts.
public protocol DemoAuthenticationRepository: AuthenticationRepository {
    func availableDemoPersonas() async -> [DemoPersona]
    func signInWithDemoPersona(personaId: String) async throws -> AuthenticatedSession
}

// MARK: - 2. EmployeeRepository

public protocol EmployeeRepository: Sendable {
    func fetchEmployee(employeeId: String) async throws -> Employee
    func fetchOrganizationAffiliation(employeeId: String) async throws -> (agency: OrganizationUnit, department: OrganizationUnit)
}

// MARK: - 3. UserProfileRepository

public protocol UserProfileRepository: Sendable {
    func fetchProfile(userId: String) async throws -> UserProfile
    func updateProfile(userId: String, displayName: String, bio: String?, preferredPronouns: String?) async throws -> UserProfile
}

// MARK: - 4. ActivityRepository

public protocol ActivityRepository: Sendable {
    func fetchDailyActivities(employeeId: String, from startDate: DateOnly, to endDate: DateOnly) async throws -> [DailyActivitySummary]
    func fetchAllDailyActivities(employeeId: String) async throws -> [DailyActivitySummary]
    func fetchDailyActivity(employeeId: String, date: DateOnly) async throws -> DailyActivitySummary?
    func fetchRevisions(dailySummaryId: String) async throws -> [DailyActivityRevision]
    func fetchPeriodSummary(employeeId: String, from startDate: DateOnly, to endDate: DateOnly, dailyThreshold: Int) async throws -> ActivityPeriodSummary
}

// MARK: - 5. PersonalGoalRepository

public protocol PersonalGoalRepository: Sendable {
    func fetchActiveGoal(userId: String) async throws -> PersonalGoal?
    func saveGoal(userId: String, periodType: PersonalGoal.PeriodType, targetCount: Int) async throws -> PersonalGoal
}

// MARK: - 6. HealthConnectionRepository

public protocol HealthConnectionRepository: Sendable {
    func fetchHealthConnection(employeeId: String) async throws -> HealthConnection?
    func fetchCapabilitySnapshot(connectionId: String) async throws -> HealthCapabilitySnapshot?
    func fetchActivitySources(connectionId: String) async throws -> [ActivitySource]
    func updateHealthConnection(_ connection: HealthConnection) async throws -> HealthConnection
}

// MARK: - 7. HealthSyncRepository

public protocol HealthSyncRepository: Sendable {
    func fetchSyncRuns(employeeId: String) async throws -> [SyncRun]
    func fetchSyncCoverage(connectionId: String) async throws -> SyncCoverage?
    func fetchSyncIssues(employeeId: String) async throws -> [SyncIssue]
    func recordSyncRun(_ run: SyncRun) async throws
    func updateSyncCoverage(_ coverage: SyncCoverage) async throws
    func resolveSyncIssues(employeeId: String) async throws
}

// MARK: - 8. WellnessProgramRepository

public protocol WellnessProgramRepository: Sendable {
    func fetchProgramsWithEditions(employeeId: String) async throws -> [ProgramWithEdition]
    func fetchActiveEditionAndIncentive(employeeId: String) async throws -> (edition: ProgramEdition, incentive: IncentiveDefinition)?
    func fetchProgramDetail(editionId: String, employeeId: String) async throws -> ProgramWithEdition
}

// MARK: - 9. IncentiveRepository

public protocol IncentiveRepository: Sendable {
    func fetchIncentiveProgress(employeeId: String, editionId: String) async throws -> IncentiveProgress
    func fetchQualification(employeeId: String, editionId: String) async throws -> IncentiveQualification?
    func fetchAllQualifications(employeeId: String) async throws -> [IncentiveQualification]
}

// MARK: - 10. NotificationRepository

public protocol NotificationRepository: Sendable {
    func fetchNotifications(userId: String) async throws -> [NotificationItem]
    func unreadCount(userId: String) async throws -> Int
    func markAsRead(notificationId: String, userId: String) async throws
    func markAllAsRead(userId: String) async throws
    func fetchNotificationPreferences(userId: String) async throws -> [NotificationPreference]
    func updateNotificationPreference(userId: String, preference: NotificationPreference) async throws -> [NotificationPreference]
}

// MARK: - 11. AnnouncementRepository

public protocol AnnouncementRepository: Sendable {
    func fetchVisibleAnnouncements(employeeId: String) async throws -> [Announcement]
    func fetchAnnouncementDetail(announcementId: String, employeeId: String) async throws -> Announcement
}

// MARK: - 12. UserPreferencesRepository

public protocol UserPreferencesRepository: Sendable {
    func fetchPreferences(userId: String) async throws -> UserPreferences
    func updatePreferences(_ preferences: UserPreferences) async throws -> UserPreferences
    func fetchResourceLinks() async -> [ResourceLink]
    func fetchSupportTopics() async -> [SupportTopic]
}
