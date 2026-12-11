import Foundation

public enum AnnouncementStatus: String, Codable, Equatable, Sendable {
    case draft
    case published
    case archived
}

public enum AnnouncementAudienceType: String, Codable, Equatable, Sendable {
    case allEmployees = "all_employees"
    case programParticipants = "program_participants"
    case specificAgency = "specific_agency"
}

/// DM050 Announcement + DM051 AnnouncementAudience
public struct Announcement: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let title: String
    public let summary: String
    public let body: String
    public let authorName: String
    public let authorId: String
    public let editionId: String?
    public let editionName: String?
    public let audienceType: AnnouncementAudienceType
    public let audienceAgencyId: String?
    public let audienceLabel: String
    public let status: AnnouncementStatus
    public let publishAt: String
    public let expiresAt: String?
    public let updatedAt: String
}

public enum NotificationCategory: String, Codable, Equatable, Sendable {
    case dailyGoal = "daily_goal"
    case missingActivity = "missing_activity"
    case syncAlert = "sync_alert"
    case healthConnection = "health_connection"
    case programReminder = "program_reminder"
    case programDeadline = "program_deadline"
    case incentiveProgress = "incentive_progress"
    case incentiveCompletion = "incentive_completion"
    case announcement

    public var displayLabel: String {
        switch self {
        case .dailyGoal: return "Daily Goal"
        case .missingActivity: return "Missing Activity"
        case .syncAlert: return "Sync Alert"
        case .healthConnection: return "Health Connection"
        case .programReminder: return "Program Reminder"
        case .programDeadline: return "Program Deadline"
        case .incentiveProgress: return "Incentive Progress"
        case .incentiveCompletion: return "Incentive Completion"
        case .announcement: return "Announcement"
        }
    }
}

/// DM055 NotificationPreference
public struct NotificationPreference: Identifiable, Codable, Equatable, Sendable {
    public var id: String { category.rawValue }
    public let category: NotificationCategory
    public let label: String
    public var inApp: Bool
    public var email: Bool
    public var mobilePush: Bool
    public let mandatory: Bool
}

/// DM056 NotificationItem
public struct NotificationItem: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let userId: String
    public let category: NotificationCategory
    public let title: String
    public let body: String
    public let destinationRoute: String?
    public let createdAt: String
    public var readAt: String?

    public var isRead: Bool { readAt != nil }
}

/// DM062 ResourceLink
public struct ResourceLink: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let label: String
    public let description: String
    public let urlString: String
    public let category: String
    public let isExternal: Bool
}

/// DM059 SupportTopic — Structured Help & Support guidance.
public struct SupportTopic: Identifiable, Equatable, Sendable {
    public let id: String
    public let category: String
    public let title: String
    public let summary: String
    public let body: String
    public let isPlaceholderGuidance: Bool
}
