import SwiftUI

/// Primary authenticated shell using native SwiftUI Bottom TabView with five tabs:
/// Home, Activity, Programs, Rewards, More.
/// Each tab owns an independent `NavigationStack` supporting native back navigation,
/// programmatic deep-linking, and tab reselection pop-to-root.
public struct EmployeeTabView: View {
    public let authenticatedSession: AuthenticatedSession

    @Environment(AppContainer.self) private var container
    @Environment(AppSession.self) private var session
    @Environment(AppRouter.self) private var router

    public init(authenticatedSession: AuthenticatedSession) {
        self.authenticatedSession = authenticatedSession
    }

    private var tabSelectionBinding: Binding<AppTab> {
        Binding(
            get: { router.selectedTab },
            set: { nextTab in
                if nextTab == router.selectedTab {
                    router.popToRoot(tab: nextTab)
                } else {
                    router.selectedTab = nextTab
                }
            }
        )
    }

    public var body: some View {
        @Bindable var bindableRouter = router
        TabView(selection: tabSelectionBinding) {
            NavigationStack(path: $bindableRouter.homePath) {
                HomeDashboardView(employeeId: authenticatedSession.employee.id, userId: authenticatedSession.account.id)
                    .navigationDestination(for: FeatureRoute.self) { route in
                        destinationView(for: route)
                    }
            }
            .tabItem {
                Label(AppTab.home.title, systemImage: AppTab.home.filledSymbolName)
            }
            .tag(AppTab.home)
            .accessibilityIdentifier(AppTab.home.accessibilityID)

            NavigationStack(path: $bindableRouter.activityPath) {
                ActivityOverviewView(employeeId: authenticatedSession.employee.id, userId: authenticatedSession.account.id)
                    .navigationDestination(for: FeatureRoute.self) { route in
                        destinationView(for: route)
                    }
            }
            .tabItem {
                Label(AppTab.activity.title, systemImage: AppTab.activity.filledSymbolName)
            }
            .tag(AppTab.activity)
            .accessibilityIdentifier(AppTab.activity.accessibilityID)

            NavigationStack(path: $bindableRouter.programsPath) {
                ProgramsListView(employeeId: authenticatedSession.employee.id)
                    .navigationDestination(for: FeatureRoute.self) { route in
                        destinationView(for: route)
                    }
            }
            .tabItem {
                Label(AppTab.programs.title, systemImage: AppTab.programs.filledSymbolName)
            }
            .tag(AppTab.programs)
            .accessibilityIdentifier(AppTab.programs.accessibilityID)

            NavigationStack(path: $bindableRouter.rewardsPath) {
                RewardsView(employeeId: authenticatedSession.employee.id)
                    .navigationDestination(for: FeatureRoute.self) { route in
                        destinationView(for: route)
                    }
            }
            .tabItem {
                Label(AppTab.rewards.title, systemImage: AppTab.rewards.filledSymbolName)
            }
            .tag(AppTab.rewards)
            .accessibilityIdentifier(AppTab.rewards.accessibilityID)

            NavigationStack(path: $bindableRouter.morePath) {
                MoreView(authenticatedSession: authenticatedSession)
                    .navigationDestination(for: FeatureRoute.self) { route in
                        destinationView(for: route)
                    }
            }
            .tabItem {
                Label(AppTab.more.title, systemImage: AppTab.more.filledSymbolName)
            }
            .badge(session.unreadNotificationCount > 0 ? session.unreadNotificationCount : 0)
            .tag(AppTab.more)
            .accessibilityIdentifier(AppTab.more.accessibilityID)
        }
        .tint(VCColors.oceanBlue)
    }

    @ViewBuilder
    private func destinationView(for route: FeatureRoute) -> some View {
        let empId = authenticatedSession.employee.id
        let usrId = authenticatedSession.account.id
        switch route {
        case .activityDetail(let date):
            DailyActivityDetailView(employeeId: empId, date: date)
        case .personalGoals:
            PersonalGoalsView(employeeId: empId, userId: usrId)
        case .programDetail(let editionId):
            ProgramDetailView(employeeId: empId, editionId: editionId)
        case .rewardDetail(let editionId):
            RewardDetailView(employeeId: empId, editionId: editionId)
        case .healthConnections:
            HealthConnectionsView(employeeId: empId)
        case .historicalSync:
            HistoricalSyncView(employeeId: empId)
        case .syncHistory:
            SyncHistoryView(employeeId: empId)
        case .activitySources:
            ActivitySourcesView(employeeId: empId)
        case .healthSetupGuidance:
            HealthSetupGuidanceView()
        case .notifications:
            NotificationsView(userId: usrId)
        case .announcements:
            AnnouncementsListView(employeeId: empId)
        case .announcementDetail(let announcementId):
            AnnouncementDetailView(employeeId: empId, announcementId: announcementId)
        case .wellnessResources:
            WellnessResourcesView()
        case .profile:
            ProfileView(authenticatedSession: authenticatedSession)
        case .settings:
            SettingsView(authenticatedSession: authenticatedSession)
        case .helpSupport:
            HelpSupportView()
        case .privacyNotice:
            PrivacyNoticeView()
        }
    }
}
