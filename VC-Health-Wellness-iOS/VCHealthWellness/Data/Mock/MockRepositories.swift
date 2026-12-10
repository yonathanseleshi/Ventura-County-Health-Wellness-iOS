import Foundation

/// Mock implementations of all 12 domain repository contracts backed by `MockWellnessStore`.
/// Replaceable with authenticated URLSession API adapters during GRD Foundation Waves.
public final class MockWellnessRepositories:
    DemoAuthenticationRepository,
    EmployeeRepository,
    UserProfileRepository,
    ActivityRepository,
    PersonalGoalRepository,
    HealthConnectionRepository,
    HealthSyncRepository,
    WellnessProgramRepository,
    IncentiveRepository,
    NotificationRepository,
    AnnouncementRepository,
    UserPreferencesRepository,
    @unchecked Sendable
{
    private let store: MockWellnessStore
    private let configuration: AppConfiguration

    public init(store: MockWellnessStore, configuration: AppConfiguration) {
        self.store = store
        self.configuration = configuration
    }

    // MARK: - AuthenticationRepository / DemoAuthenticationRepository

    public func availableDemoPersonas() async -> [DemoPersona] {
        guard configuration.isDemoAuthenticationAllowed else { return [] }
        return await store.snapshot.personas
    }

    public func signInWithDemoPersona(personaId: String) async throws -> AuthenticatedSession {
        guard configuration.isDemoAuthenticationAllowed else {
            throw AppError.authenticationUnavailableInRelease
        }
        let snap = await store.snapshot
        guard let persona = snap.personas.first(where: { $0.id == personaId }) else {
            throw AppError.personaNotFound(personaId)
        }
        guard let account = snap.accounts.first(where: { $0.id == persona.userId }),
              let employee = snap.employees.first(where: { $0.id == persona.employeeId }),
              let profile = snap.profiles.first(where: { $0.userId == persona.userId }),
              let onboarding = snap.onboardingByUser[persona.userId] else {
            throw AppError.personaNotFound(personaId)
        }
        await store.setCurrentPersonaId(personaId)
        return AuthenticatedSession(
            account: account,
            employee: employee,
            profile: profile,
            roles: persona.roles,
            onboarding: onboarding
        )
    }

    public func signOut() async {
        await store.setCurrentPersonaId(nil)
    }

    public func restoreSession() async -> AuthenticatedSession? {
        guard configuration.isDemoAuthenticationAllowed,
              let personaId = await store.currentPersonaId else {
            return nil
        }
        return try? await signInWithDemoPersona(personaId: personaId)
    }

    public func fetchOnboardingProgress(userId: String) async throws -> OnboardingProgress {
        let snap = await store.snapshot
        guard let progress = snap.onboardingByUser[userId] else {
            throw AppError.notFound("Onboarding progress not found.")
        }
        return progress
    }

    public func updateOnboardingProgress(_ progress: OnboardingProgress) async throws -> OnboardingProgress {
        await store.updateOnboarding(progress)
    }

    // MARK: - EmployeeRepository

    public func fetchEmployee(employeeId: String) async throws -> Employee {
        let snap = await store.snapshot
        guard let employee = snap.employees.first(where: { $0.id == employeeId }) else {
            throw AppError.notFound("Employee not found.")
        }
        return employee
    }

    public func fetchOrganizationAffiliation(employeeId: String) async throws -> (agency: OrganizationUnit, department: OrganizationUnit) {
        let snap = await store.snapshot
        guard let membership = snap.memberships.first(where: { $0.employeeId == employeeId && $0.isPrimary }),
              let agency = snap.agencies.first(where: { $0.id == membership.organizationUnitId }),
              let dept = snap.departments.first(where: { $0.id == membership.departmentUnitId }) else {
            throw AppError.notFound("Organization affiliation not found.")
        }
        return (agency, dept)
    }

    // MARK: - UserProfileRepository

    public func fetchProfile(userId: String) async throws -> UserProfile {
        let snap = await store.snapshot
        guard let profile = snap.profiles.first(where: { $0.userId == userId }) else {
            throw AppError.notFound("Profile not found.")
        }
        return profile
    }

    public func updateProfile(userId: String, displayName: String, bio: String?, preferredPronouns: String?) async throws -> UserProfile {
        try await store.updateProfile(userId: userId, displayName: displayName, bio: bio, preferredPronouns: preferredPronouns)
    }

    // MARK: - ActivityRepository

    public func fetchDailyActivities(employeeId: String, from startDate: DateOnly, to endDate: DateOnly) async throws -> [DailyActivitySummary] {
        let all = await store.snapshot.dailyActivitiesByEmployee[employeeId] ?? []
        return all.filter { $0.activityDate >= startDate && $0.activityDate <= endDate }
    }

    public func fetchAllDailyActivities(employeeId: String) async throws -> [DailyActivitySummary] {
        await store.snapshot.dailyActivitiesByEmployee[employeeId] ?? []
    }

    public func fetchDailyActivity(employeeId: String, date: DateOnly) async throws -> DailyActivitySummary? {
        let all = await store.snapshot.dailyActivitiesByEmployee[employeeId] ?? []
        return all.first { $0.activityDate == date }
    }

    public func fetchRevisions(dailySummaryId: String) async throws -> [DailyActivityRevision] {
        await store.snapshot.activityRevisions.filter { $0.dailySummaryId == dailySummaryId }
    }

    public func fetchPeriodSummary(employeeId: String, from startDate: DateOnly, to endDate: DateOnly, dailyThreshold: Int) async throws -> ActivityPeriodSummary {
        let records = await store.snapshot.dailyActivitiesByEmployee[employeeId] ?? []
        let evalDate = store.clock.today
        return ActivityIncentiveRules.computeActivityPeriodSummary(
            employeeId: employeeId,
            records: records,
            startDate: startDate,
            endDate: endDate,
            evaluationDate: evalDate,
            dailyThreshold: dailyThreshold
        )
    }

    // MARK: - PersonalGoalRepository

    public func fetchActiveGoal(userId: String) async throws -> PersonalGoal? {
        await store.snapshot.personalGoals.first { $0.userId == userId && $0.status == .active }
    }

    public func saveGoal(userId: String, periodType: PersonalGoal.PeriodType, targetCount: Int) async throws -> PersonalGoal {
        try await store.savePersonalGoal(userId: userId, periodType: periodType, targetCount: targetCount)
    }

    // MARK: - HealthConnectionRepository

    public func fetchHealthConnection(employeeId: String) async throws -> HealthConnection? {
        await store.snapshot.healthConnections.first { $0.employeeId == employeeId }
    }

    public func fetchCapabilitySnapshot(connectionId: String) async throws -> HealthCapabilitySnapshot? {
        await store.snapshot.capabilitySnapshots.first { $0.connectionId == connectionId }
    }

    public func fetchActivitySources(connectionId: String) async throws -> [ActivitySource] {
        await store.snapshot.activitySources.filter { $0.connectionId == connectionId }
    }

    public func updateHealthConnection(_ connection: HealthConnection) async throws -> HealthConnection {
        await store.updateHealthConnection(connection)
    }

    // MARK: - HealthSyncRepository

    public func fetchSyncRuns(employeeId: String) async throws -> [SyncRun] {
        await store.snapshot.syncRuns.filter { $0.employeeId == employeeId }
    }

    public func fetchSyncCoverage(connectionId: String) async throws -> SyncCoverage? {
        await store.snapshot.syncCoverages.first { $0.connectionId == connectionId }
    }

    public func fetchSyncIssues(employeeId: String) async throws -> [SyncIssue] {
        await store.snapshot.syncIssues.filter { $0.employeeId == employeeId && $0.status == "open" }
    }

    public func recordSyncRun(_ run: SyncRun) async throws {
        await store.addSyncRun(run)
    }

    public func updateSyncCoverage(_ coverage: SyncCoverage) async throws {
        await store.updateSyncCoverage(coverage)
    }

    public func resolveSyncIssues(employeeId: String) async throws {
        await store.resolveSyncIssues(employeeId: employeeId)
    }

    // MARK: - WellnessProgramRepository

    public func fetchProgramsWithEditions(employeeId: String) async throws -> [ProgramWithEdition] {
        let snap = await store.snapshot
        return snap.editions.compactMap { edition in
            guard let program = snap.programs.first(where: { $0.id == edition.programId }) else { return nil }
            let incentive = snap.incentives.first { $0.editionId == edition.id }
            let participation = snap.participations.first { $0.editionId == edition.id && $0.employeeId == employeeId }
            return ProgramWithEdition(program: program, edition: edition, incentive: incentive, participation: participation)
        }
    }

    public func fetchActiveEditionAndIncentive(employeeId: String) async throws -> (edition: ProgramEdition, incentive: IncentiveDefinition)? {
        let snap = await store.snapshot
        guard let edition = snap.editions.first(where: { $0.status == .active }),
              let incentive = snap.incentives.first(where: { $0.editionId == edition.id }) else {
            return nil
        }
        return (edition, incentive)
    }

    public func fetchProgramDetail(editionId: String, employeeId: String) async throws -> ProgramWithEdition {
        let all = try await fetchProgramsWithEditions(employeeId: employeeId)
        guard let found = all.first(where: { $0.edition.id == editionId }) else {
            throw AppError.notFound("Wellness program edition not found.")
        }
        return found
    }

    // MARK: - IncentiveRepository

    public func fetchIncentiveProgress(employeeId: String, editionId: String) async throws -> IncentiveProgress {
        let snap = await store.snapshot
        let edition = snap.editions.first { $0.id == editionId }
        let incentive = snap.incentives.first { $0.editionId == editionId }
        let records = snap.dailyActivitiesByEmployee[employeeId] ?? []
        let histQual = snap.qualifications.first { $0.employeeId == employeeId && $0.editionId == editionId }
        return ActivityIncentiveRules.evaluateIncentiveProgress(
            employeeId: employeeId,
            edition: edition,
            incentive: incentive,
            records: records,
            evaluationDate: store.clock.today,
            historicalQualification: histQual
        )
    }

    public func fetchQualification(employeeId: String, editionId: String) async throws -> IncentiveQualification? {
        await store.snapshot.qualifications.first { $0.employeeId == employeeId && $0.editionId == editionId }
    }

    public func fetchAllQualifications(employeeId: String) async throws -> [IncentiveQualification] {
        await store.snapshot.qualifications.filter { $0.employeeId == employeeId }
    }

    // MARK: - NotificationRepository

    public func fetchNotifications(userId: String) async throws -> [NotificationItem] {
        await store.snapshot.notifications
            .filter { $0.userId == userId }
            .sorted { $0.createdAt > $1.createdAt }
    }

    public func unreadCount(userId: String) async throws -> Int {
        await store.snapshot.notifications.filter { $0.userId == userId && !$0.isRead }.count
    }

    public func markAsRead(notificationId: String, userId: String) async throws {
        await store.markNotificationRead(notificationId: notificationId, userId: userId)
    }

    public func markAllAsRead(userId: String) async throws {
        await store.markAllNotificationsRead(userId: userId)
    }

    public func fetchNotificationPreferences(userId: String) async throws -> [NotificationPreference] {
        await store.snapshot.notificationPreferencesByUser[userId] ?? SyntheticDatasetFixture.defaultNotificationPreferences()
    }

    public func updateNotificationPreference(userId: String, preference: NotificationPreference) async throws -> [NotificationPreference] {
        await store.updateNotificationPreference(userId: userId, preference: preference)
    }

    // MARK: - AnnouncementRepository

    public func fetchVisibleAnnouncements(employeeId: String) async throws -> [Announcement] {
        let snap = await store.snapshot
        let agencyId = snap.memberships.first(where: { $0.employeeId == employeeId && $0.isPrimary })?.organizationUnitId
        let enrolledEditionIds = Set(
            snap.participations
                .filter { $0.employeeId == employeeId && $0.enrollmentStatus != "not_enrolled" }
                .map(\.editionId)
        )
        return snap.announcements
            .filter {
                ActivityIncentiveRules.isAnnouncementVisibleToEmployee(
                    announcement: $0,
                    agencyId: agencyId,
                    enrolledEditionIds: enrolledEditionIds,
                    evaluationTimestampIso: SyntheticDatasetFixture.simulatedNowIso
                )
            }
            .sorted { $0.publishAt > $1.publishAt }
    }

    public func fetchAnnouncementDetail(announcementId: String, employeeId: String) async throws -> Announcement {
        let visible = try await fetchVisibleAnnouncements(employeeId: employeeId)
        guard let match = visible.first(where: { $0.id == announcementId }) else {
            throw AppError.unauthorizedResource
        }
        return match
    }

    // MARK: - UserPreferencesRepository

    public func fetchPreferences(userId: String) async throws -> UserPreferences {
        if let prefs = await store.snapshot.preferencesByUser[userId] {
            return prefs
        }
        return UserPreferences(
            userId: userId,
            compactDensity: false,
            emailDigestEnabled: true,
            showPersonalGoalOnDashboard: true,
            privacySummaryAcknowledged: true,
            privacyNoticeVersion: "PROTOTYPE-DRAFT-2027.1"
        )
    }

    public func updatePreferences(_ preferences: UserPreferences) async throws -> UserPreferences {
        await store.updateUserPreferences(preferences)
    }

    public func fetchResourceLinks() async -> [ResourceLink] {
        await store.snapshot.resourceLinks
    }

    public func fetchSupportTopics() async -> [SupportTopic] {
        await store.snapshot.supportTopics
    }
}
