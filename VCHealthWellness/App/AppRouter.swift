import SwiftUI
import Observation

/// Manages selected tab and independent `NavigationPath` stacks per tab,
/// supporting notification deep-linking and tab reselection pop-to-root.
@MainActor
@Observable
public final class AppRouter {
    public var selectedTab: AppTab = .home
    public var homePath = NavigationPath()
    public var activityPath = NavigationPath()
    public var programsPath = NavigationPath()
    public var rewardsPath = NavigationPath()
    public var morePath = NavigationPath()

    public init() {}

    public func push(_ route: FeatureRoute, on tab: AppTab? = nil) {
        let target = tab ?? selectedTab
        selectedTab = target
        switch target {
        case .home: homePath.append(route)
        case .activity: activityPath.append(route)
        case .programs: programsPath.append(route)
        case .rewards: rewardsPath.append(route)
        case .more: morePath.append(route)
        }
    }

    public func popToRoot(tab: AppTab) {
        switch tab {
        case .home: homePath = NavigationPath()
        case .activity: activityPath = NavigationPath()
        case .programs: programsPath = NavigationPath()
        case .rewards: rewardsPath = NavigationPath()
        case .more: morePath = NavigationPath()
        }
    }

    public func resetAllPaths() {
        selectedTab = .home
        homePath = NavigationPath()
        activityPath = NavigationPath()
        programsPath = NavigationPath()
        rewardsPath = NavigationPath()
        morePath = NavigationPath()
    }

    /// Routes an in-app notification destination string to the appropriate tab and detail view.
    public func navigateToNotificationRoute(_ routeString: String?) {
        guard let routeString else { return }
        if routeString == "activity" {
            selectedTab = .activity
            popToRoot(tab: .activity)
        } else if routeString.hasPrefix("activity/") {
            let iso = String(routeString.dropFirst("activity/".count))
            if let date = DateOnly(isoString: iso) {
                selectedTab = .activity
                popToRoot(tab: .activity)
                activityPath.append(FeatureRoute.activityDetail(date))
            }
        } else if routeString == "rewards" {
            selectedTab = .rewards
            popToRoot(tab: .rewards)
        } else if routeString == "health-connections" {
            selectedTab = .more
            popToRoot(tab: .more)
            morePath.append(FeatureRoute.healthConnections)
        } else if routeString.hasPrefix("announcements/") {
            let id = String(routeString.dropFirst("announcements/".count))
            selectedTab = .more
            popToRoot(tab: .more)
            morePath.append(FeatureRoute.announcementDetail(announcementId: id))
        }
    }
}
