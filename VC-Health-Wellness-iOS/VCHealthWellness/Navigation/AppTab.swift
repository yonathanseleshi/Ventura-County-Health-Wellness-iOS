import Foundation

/// Five mandatory primary Bottom Tab destinations approved by County stakeholders.
public enum AppTab: String, CaseIterable, Identifiable, Hashable {
    case home
    case activity
    case programs
    case rewards
    case more

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .home: return "Home"
        case .activity: return "Activity"
        case .programs: return "Programs"
        case .rewards: return "Rewards"
        case .more: return "More"
        }
    }

    public var filledSymbolName: String {
        switch self {
        case .home: return "house.fill"
        case .activity: return "figure.walk"
        case .programs: return "list.bullet.rectangle.fill"
        case .rewards: return "trophy.fill"
        case .more: return "ellipsis.circle.fill"
        }
    }

    public var accessibilityID: String {
        switch self {
        case .home: return AccessibilityID.navHome
        case .activity: return AccessibilityID.navActivity
        case .programs: return AccessibilityID.navPrograms
        case .rewards: return AccessibilityID.navRewards
        case .more: return AccessibilityID.navMore
        }
    }
}

/// Feature-level typed navigation routes pushed onto each tab's independent `NavigationStack`.
public enum FeatureRoute: Hashable {
    case activityDetail(DateOnly)
    case personalGoals
    case programDetail(editionId: String)
    case rewardDetail(editionId: String)
    case healthConnections
    case historicalSync
    case syncHistory
    case activitySources
    case healthSetupGuidance
    case notifications
    case announcements
    case announcementDetail(announcementId: String)
    case wellnessResources
    case profile
    case settings
    case helpSupport
    case privacyNotice
}
