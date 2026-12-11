import Foundation

/// Optional feature flags — all optional engagement capabilities remain disabled
/// by default for the initial release baseline.
public struct FeatureFlag: Identifiable, Codable, Equatable, Sendable {
    public let key: String
    public let name: String
    public let description: String
    public var enabled: Bool
    public let classification: String

    public var id: String { key }
}

public struct FeatureAvailability: Sendable, Equatable {
    public var activityInsightsEnabled: Bool
    public var achievementsEnabled: Bool
    public var challengesEnabled: Bool
    public var leaderboardsEnabled: Bool
    public var groupsEnabled: Bool
    public var communityEnabled: Bool
    public var employeeMessagingEnabled: Bool

    public static let initialReleaseDefault = FeatureAvailability(
        activityInsightsEnabled: false,
        achievementsEnabled: false,
        challengesEnabled: false,
        leaderboardsEnabled: false,
        groupsEnabled: false,
        communityEnabled: false,
        employeeMessagingEnabled: false
    )
}
