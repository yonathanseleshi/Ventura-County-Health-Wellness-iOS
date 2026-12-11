import SwiftUI

/// Primary Employee Dashboard (Home tab).
/// Derives all values from centralized repositories — zero hardcoded metrics.
public struct HomeDashboardView: View {
    public let employeeId: String
    public let userId: String

    @Environment(AppContainer.self) private var container
    @Environment(AppSession.self) private var session
    @Environment(AppRouter.self) private var router

    @State private var dashboardState: LoadableState<EmployeeDashboard> = .loading

    public init(employeeId: String, userId: String) {
        self.employeeId = employeeId
        self.userId = userId
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: VCSpacing.space4) {
                if container.configuration.environmentMode == .demonstration {
                    PrototypeBanner(
                        simulatedDateLabel: container.clock.today.formattedLong(),
                        isNativeHealthKitDevMode: container.isNativeHealthKitDevMode
                    )
                }

                if container.syncCoordinator.isOfflineSimulationEnabled {
                    OfflineStateView(pendingCount: container.syncCoordinator.pendingBatches(for: employeeId).count)
                }

                if let feedback = container.syncCoordinator.lastSyncFeedback {
                    FeedbackBanner(title: "Synchronization Update", message: feedback, tone: .secondary, systemImage: "checkmark.circle.fill")
                }

                if let syncError = container.syncCoordinator.lastSyncError {
                    FeedbackBanner(title: "Synchronization Notice", message: syncError, tone: .accent, systemImage: "exclamationmark.triangle.fill")
                }

                switch dashboardState {
                case .idle, .loading:
                    LoadingStateView(message: "Loading your wellness dashboard...")
                case .empty(let message):
                    EmptyStateView(title: "No Wellness Data", message: message)
                case .failed(let message):
                    ErrorStateView(message: message) {
                        Task { await loadDashboard() }
                    }
                case .loaded(let dashboard):
                    dashboardContent(dashboard)
                }
            }
            .padding(VCSpacing.space4)
        }
        .background(VCColors.canvas)
        .navigationTitle("Home")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Text("VC WELLNESS")
                    .font(VCTypography.caption.weight(.bold))
                    .foregroundStyle(VCColors.oceanBlue)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    router.push(.notifications, on: .home)
                } label: {
                    ZStack(alignment: .topTrailing) {
                        Image(systemName: "bell.fill")
                            .foregroundStyle(VCColors.oceanBlue)
                        if session.unreadNotificationCount > 0 {
                            Circle()
                                .fill(VCColors.forestGreen)
                                .frame(width: 9, height: 9)
                                .offset(x: 3, y: -2)
                        }
                    }
                    .frame(minWidth: 44, minHeight: 44)
                }
                .accessibilityLabel("Notifications, \(session.unreadNotificationCount) unread")
                .accessibilityIdentifier(AccessibilityID.dashboardNotificationsButton)
            }
        }
        .refreshable {
            await loadDashboard()
        }
        .task(id: employeeId) {
            await loadDashboard()
        }
    }

    @ViewBuilder
    private func dashboardContent(_ d: EmployeeDashboard) -> some View {
        PageHeader(
            title: "Hello, \(d.employee.firstName)",
            subtitle: "\(d.activityDate.formattedLong()) · \(d.agencyName)"
        )

        DailyStepCard(
            summary: d.todaySummary,
            dailyThreshold: d.dailyThreshold,
            progressPercent: d.dailyProgressPercent,
            goalAchieved: d.dailyGoalAchieved,
            lastSyncLabel: d.healthConnection?.lastBackendUploadAt ?? "Not synced",
            onViewActivity: {
                router.selectedTab = .activity
            }
        )

        if let edition = d.activeEdition, let progress = d.incentiveProgress {
            IncentiveProgressCard(
                edition: edition,
                progress: progress,
                qualification: d.incentiveQualification,
                onViewRewards: {
                    router.selectedTab = .rewards
                }
            )
        }

        if let personalGoal = d.personalGoal, let goalProgress = d.personalGoalProgress {
            PersonalGoalCard(goal: personalGoal, progress: goalProgress) {
                router.push(.personalGoals, on: .home)
            }
        }

        ContentCard(backgroundColor: VCColors.surface, borderColor: VCColors.border) {
            VStack(alignment: .leading, spacing: VCSpacing.space3) {
                SectionHeader(
                    title: "Last 7 Days",
                    trailingActionTitle: "Full History",
                    trailingAction: { router.selectedTab = .activity }
                )
                if d.recentSevenDays.isEmpty {
                    Text("No recent synchronized activity available yet. Connect Apple Health to begin tracking.")
                        .font(VCTypography.supporting)
                        .foregroundStyle(VCColors.textSecondary)
                } else {
                    WeeklyActivityChart(
                        records: d.recentSevenDays,
                        dailyThreshold: d.dailyThreshold,
                        evaluationDate: d.activityDate
                    )
                }
            }
        }

        HealthPlatformCard(
            connection: d.healthConnection,
            isSyncing: container.syncCoordinator.isSyncing,
            isSyntheticMode: container.syncCoordinator.isUsingSyntheticHealthKit,
            onSyncNow: {
                Task {
                    _ = await container.syncCoordinator.performSyncNow(employeeId: employeeId, mode: .manual)
                    await loadDashboard()
                }
            },
            onOpenConnections: {
                router.push(.healthConnections, on: .home)
            }
        )

        if !d.recentAnnouncements.isEmpty {
            VStack(alignment: .leading, spacing: VCSpacing.space3) {
                SectionHeader(
                    title: "Wellness Announcements",
                    trailingActionTitle: "View All",
                    trailingAction: { router.push(.announcements, on: .home) }
                )
                ForEach(d.recentAnnouncements.prefix(2)) { announcement in
                    Button {
                        router.push(.announcementDetail(announcementId: announcement.id), on: .home)
                    } label: {
                        ContentCard(backgroundColor: VCColors.surface, borderColor: VCColors.border) {
                            VStack(alignment: .leading, spacing: VCSpacing.space1) {
                                Text(announcement.title)
                                    .font(VCTypography.bodyEmphasis)
                                    .foregroundStyle(VCColors.headingOnLight)
                                    .multilineTextAlignment(.leading)
                                Text(announcement.summary)
                                    .font(VCTypography.supporting)
                                    .foregroundStyle(VCColors.textSecondary)
                                    .multilineTextAlignment(.leading)
                                Text(announcement.audienceLabel)
                                    .font(VCTypography.caption)
                                    .foregroundStyle(VCColors.textMuted)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func loadDashboard() async {
        do {
            let today = container.clock.today
            let employee = try await container.employeeRepository.fetchEmployee(employeeId: employeeId)
            let profile = try await container.profileRepository.fetchProfile(userId: userId)
            let org = try await container.employeeRepository.fetchOrganizationAffiliation(employeeId: employeeId)
            let activeProgram = try await container.programRepository.fetchActiveEditionAndIncentive(employeeId: employeeId)
            let dailyThreshold = activeProgram?.incentive.ruleVersion.dailyThreshold ?? 5000

            let allRecords = try await container.activityRepository.fetchAllDailyActivities(employeeId: employeeId)
            let todaySummary = allRecords.first { $0.activityDate == today }
            let sevenDaysStart = today.addingDays(-6)
            let recentSeven = allRecords.filter { $0.activityDate >= sevenDaysStart && $0.activityDate <= today }

            let dailyPercent: Double
            if let eligible = todaySummary?.eligibleCount, dailyThreshold > 0 {
                dailyPercent = ((Double(eligible) / Double(dailyThreshold)) * 1000.0).rounded() / 10.0
            } else {
                dailyPercent = 0
            }
            let dailyGoalAchieved = ActivityIncentiveRules.satisfiesStepThreshold(
                todaySummary,
                threshold: dailyThreshold,
                evaluationDate: today
            )

            var incentiveProgress: IncentiveProgress? = nil
            var qualification: IncentiveQualification? = nil
            if let edition = activeProgram?.edition {
                incentiveProgress = try await container.incentiveRepository.fetchIncentiveProgress(employeeId: employeeId, editionId: edition.id)
                qualification = try await container.incentiveRepository.fetchQualification(employeeId: employeeId, editionId: edition.id)
            }

            let personalGoal = try await container.personalGoalRepository.fetchActiveGoal(userId: userId)
            let personalGoalProgress = personalGoal.map {
                ActivityIncentiveRules.evaluatePersonalGoalProgress(goal: $0, records: allRecords, evaluationDate: today)
            }

            let healthConn = try await container.healthConnectionRepository.fetchHealthConnection(employeeId: employeeId)
            let syncCoverage: SyncCoverage?
            if let connId = healthConn?.id {
                syncCoverage = try await container.healthSyncRepository.fetchSyncCoverage(connectionId: connId)
            } else {
                syncCoverage = nil
            }
            let announcements = try await container.announcementRepository.fetchVisibleAnnouncements(employeeId: employeeId)
            await session.refreshUnreadNotifications()

            let model = EmployeeDashboard(
                employee: employee,
                profile: profile,
                agencyName: org.agency.name,
                departmentName: org.department.name,
                activityDate: today,
                todaySummary: todaySummary,
                dailyThreshold: dailyThreshold,
                dailyProgressPercent: dailyPercent,
                dailyGoalAchieved: dailyGoalAchieved,
                recentSevenDays: recentSeven,
                activeEdition: activeProgram?.edition,
                activeIncentive: activeProgram?.incentive,
                incentiveProgress: incentiveProgress,
                incentiveQualification: qualification,
                personalGoal: personalGoal,
                personalGoalProgress: personalGoalProgress,
                healthConnection: healthConn,
                syncCoverage: syncCoverage,
                recentAnnouncements: announcements,
                unreadNotificationCount: session.unreadNotificationCount
            )
            dashboardState = .loaded(model)
        } catch {
            dashboardState = .failed(error.localizedDescription)
        }
    }
}
