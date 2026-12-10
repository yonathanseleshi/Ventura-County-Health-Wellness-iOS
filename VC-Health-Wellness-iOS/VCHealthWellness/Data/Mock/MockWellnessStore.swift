import Foundation

/// Thread-safe in-memory actor backing all mock repositories during stakeholder demonstration.
/// Ensures Home, Activity, Programs, Rewards, Notifications, Profile, and Health Connections
/// always read and mutate the exact same deterministic dataset.
public actor MockWellnessStore {
    public private(set) var snapshot: SyntheticDatasetSnapshot
    public private(set) var currentPersonaId: String?
    public let clock: ApplicationClock

    public init(clock: ApplicationClock = SimulatedApplicationClock()) {
        self.clock = clock
        self.snapshot = SyntheticDatasetFixture.create()
    }

    public func resetDemoData() {
        self.snapshot = SyntheticDatasetFixture.create()
    }

    public func setCurrentPersonaId(_ id: String?) {
        self.currentPersonaId = id
    }

    public func updateProfile(
        userId: String,
        displayName: String,
        bio: String?,
        preferredPronouns: String?
    ) throws -> UserProfile {
        guard let idx = snapshot.profiles.firstIndex(where: { $0.userId == userId }) else {
            throw AppError.notFound("User profile not found.")
        }
        snapshot.profiles[idx].displayName = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        snapshot.profiles[idx].bio = bio?.trimmingCharacters(in: .whitespacesAndNewlines)
        snapshot.profiles[idx].preferredPronouns = preferredPronouns?.trimmingCharacters(in: .whitespacesAndNewlines)
        snapshot.profiles[idx].updatedAt = SyntheticDatasetFixture.simulatedNowIso
        return snapshot.profiles[idx]
    }

    public func updateOnboarding(_ progress: OnboardingProgress) -> OnboardingProgress {
        snapshot.onboardingByUser[progress.userId] = progress
        return progress
    }

    public func savePersonalGoal(
        userId: String,
        periodType: PersonalGoal.PeriodType,
        targetCount: Int
    ) throws -> PersonalGoal {
        guard targetCount >= 500 && targetCount <= 100_000 else {
            throw AppError.invalidInput("Please enter a personal step goal between 500 and 100,000 steps.")
        }
        if let idx = snapshot.personalGoals.firstIndex(where: { $0.userId == userId && $0.status == .active }) {
            snapshot.personalGoals[idx].periodType = periodType
            snapshot.personalGoals[idx].targetCount = targetCount
            snapshot.personalGoals[idx].updatedAt = SyntheticDatasetFixture.simulatedNowIso
            return snapshot.personalGoals[idx]
        }
        let created = PersonalGoal(
            id: "PG-\(UUID().uuidString.prefix(8))",
            userId: userId,
            activityTypeCode: "steps",
            periodType: periodType,
            targetCount: targetCount,
            startDate: clock.today,
            endDate: nil,
            status: .active,
            updatedAt: SyntheticDatasetFixture.simulatedNowIso
        )
        snapshot.personalGoals.append(created)
        return created
    }

    public func updateHealthConnection(_ connection: HealthConnection) -> HealthConnection {
        if let idx = snapshot.healthConnections.firstIndex(where: { $0.id == connection.id }) {
            snapshot.healthConnections[idx] = connection
        } else {
            snapshot.healthConnections.append(connection)
        }
        return connection
    }

    public func addSyncRun(_ run: SyncRun) {
        snapshot.syncRuns.insert(run, at: 0)
    }

    public func updateSyncCoverage(_ coverage: SyncCoverage) {
        if let idx = snapshot.syncCoverages.firstIndex(where: { $0.connectionId == coverage.connectionId }) {
            snapshot.syncCoverages[idx] = coverage
        } else {
            snapshot.syncCoverages.append(coverage)
        }
    }

    public func resolveSyncIssues(employeeId: String) {
        for idx in snapshot.syncIssues.indices where snapshot.syncIssues[idx].employeeId == employeeId {
            let issue = snapshot.syncIssues[idx]
            snapshot.syncIssues[idx] = SyncIssue(
                id: issue.id,
                connectionId: issue.connectionId,
                employeeId: issue.employeeId,
                syncRunId: issue.syncRunId,
                category: issue.category,
                severity: issue.severity,
                status: "resolved",
                occurredAt: issue.occurredAt,
                resolvedAt: SyntheticDatasetFixture.simulatedNowIso,
                sanitizedDetails: issue.sanitizedDetails,
                recommendedAction: issue.recommendedAction
            )
        }
    }

    public func upsertDailyActivity(_ summary: DailyActivitySummary) {
        var list = snapshot.dailyActivitiesByEmployee[summary.employeeId] ?? []
        if let idx = list.firstIndex(where: { $0.activityDate == summary.activityDate }) {
            list[idx] = summary
        } else {
            list.append(summary)
        }
        list.sort { $0.activityDate < $1.activityDate }
        snapshot.dailyActivitiesByEmployee[summary.employeeId] = list
    }

    public func markNotificationRead(notificationId: String, userId: String) {
        guard let idx = snapshot.notifications.firstIndex(where: { $0.id == notificationId && $0.userId == userId }) else {
            return
        }
        if snapshot.notifications[idx].readAt == nil {
            snapshot.notifications[idx].readAt = SyntheticDatasetFixture.simulatedNowIso
        }
    }

    public func markAllNotificationsRead(userId: String) {
        for idx in snapshot.notifications.indices where snapshot.notifications[idx].userId == userId && snapshot.notifications[idx].readAt == nil {
            snapshot.notifications[idx].readAt = SyntheticDatasetFixture.simulatedNowIso
        }
    }

    public func updateNotificationPreference(userId: String, preference: NotificationPreference) -> [NotificationPreference] {
        var prefs = snapshot.notificationPreferencesByUser[userId] ?? SyntheticDatasetFixture.defaultNotificationPreferences()
        if let idx = prefs.firstIndex(where: { $0.category == preference.category }) {
            if !prefs[idx].mandatory {
                prefs[idx] = preference
            }
        }
        snapshot.notificationPreferencesByUser[userId] = prefs
        return prefs
    }

    public func updateUserPreferences(_ preferences: UserPreferences) -> UserPreferences {
        snapshot.preferencesByUser[preferences.userId] = preferences
        return preferences
    }
}
