import Foundation

public enum ActivityCoverageStatus: String, Codable, Equatable, Sendable {
    case reported
    case confirmedZero = "confirmed_zero"
    case missing
    case pendingSync = "pending_sync"
    case future
}

public enum ActivityValidationStatus: String, Codable, Equatable, Sendable {
    case validated
    case pendingValidation = "pending_validation"
    case rejected
    case manualExcluded = "manual_excluded"
    case unresolved
}

/// Unified display state for calendar cells, activity lists, and detail screens.
public enum ActivityCoverageDisplayState: String, Codable, Equatable, Sendable {
    case future
    case missing
    case pendingSync = "pending_sync"
    case pendingValidation = "pending_validation"
    case rejected
    case unresolved
    case confirmedZero = "confirmed_zero"
    case qualifying
    case belowThreshold = "below_threshold"

    public var label: String {
        switch self {
        case .future: return "Future Date"
        case .missing: return "Missing Data"
        case .pendingSync: return "Pending Sync"
        case .pendingValidation: return "Pending Validation"
        case .rejected: return "Rejected Activity"
        case .unresolved: return "Unresolved Activity"
        case .confirmedZero: return "Confirmed Zero"
        case .qualifying: return "Qualifying Day"
        case .belowThreshold: return "Below Daily Goal"
        }
    }

    public var systemSymbolName: String {
        switch self {
        case .future: return "calendar"
        case .missing: return "questionmark.circle.fill"
        case .pendingSync: return "arrow.triangle.2.circlepath.circle.fill"
        case .pendingValidation: return "clock.fill"
        case .rejected: return "xmark.octagon.fill"
        case .unresolved: return "exclamationmark.circle.fill"
        case .confirmedZero: return "minus.circle.fill"
        case .qualifying: return "checkmark.circle.fill"
        case .belowThreshold: return "circle.lefthalf.filled"
        }
    }
}

public enum ActivityProvenanceClassification: String, Codable, Equatable, Sendable {
    case automaticSupported = "automatic_supported"
    case identifiableManualEntry = "identifiable_manual_entry"
    case unknownProvenance = "unknown_provenance"
}

/// DM025 ActivityType — Initial release supports step counts only.
public struct ActivityType: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let code: String
    public let name: String
    public let unit: String
    public let enabled: Bool

    public static let steps = ActivityType(
        id: "ACT-STEPS",
        code: "steps",
        name: "Steps",
        unit: "steps",
        enabled: true
    )
}

/// DM026 ActivityRecord — Native HealthKit step sample with provenance metadata.
public struct ActivityRecord: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let healthKitSampleUUID: String
    public let employeeId: String
    public let activityTypeCode: String
    public let stepCount: Int
    public let startDate: Date
    public let endDate: Date
    public let sourceBundleIdentifier: String
    public let sourceDisplayName: String
    public let sourceVersion: String?
    public let deviceModel: String?
    /// Reflects `HKMetadataKeyWasUserEntered` when present. `nil` means metadata was absent (not proof of automatic recording).
    public let wasUserEntered: Bool?
    public let provenance: ActivityProvenanceClassification
    public let retrievedAt: Date
}

/// DM027 ActivityRecordChange — Incremental added/deleted HealthKit sample event.
public struct ActivityRecordChange: Identifiable, Codable, Equatable, Sendable {
    public enum Operation: String, Codable, Equatable, Sendable {
        case added
        case deleted
    }

    public let id: String
    public let sampleUUID: String
    public let operation: Operation
    public let observedAt: Date
}

/// DM030 ActivityValidationResult — Auditable per-record eligibility evaluation.
public struct ActivityValidationResult: Identifiable, Codable, Equatable, Sendable {
    public enum Disposition: String, Codable, Equatable, Sendable {
        case accepted
        case excludedManual = "excluded_manual"
        case reviewRequired = "review_required"
        case rejected
    }

    public let id: String
    public let recordId: String
    public let disposition: Disposition
    public let reasonCode: String
    public let evaluatedAt: Date
}

/// DM031 DailyActivitySummary — Materialized authoritative daily step record.
/// Missing values are explicitly `nil` and are never silently coerced to zero.
public struct DailyActivitySummary: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let employeeId: String
    public let activityTypeCode: String
    public let activityDate: DateOnly
    public let timezone: String
    public let recordedCount: Int?
    public let eligibleCount: Int?
    public let excludedManualCount: Int
    public let coverageStatus: ActivityCoverageStatus
    public let validationStatus: ActivityValidationStatus
    public let sourceSummary: String?
    public let calculationVersion: String
    public let calculatedAt: String
    public let lastSyncAt: String?
}

/// DM032 DailyActivityRevision — Traceable recalculation history.
public struct DailyActivityRevision: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let dailySummaryId: String
    public let revision: Int
    public let previousEligibleCount: Int?
    public let newEligibleCount: Int?
    public let reason: String
    public let policyVersion: String
    public let calculatedAt: String
}

/// DM034 PersonalGoal — Independent of official County program rules.
public struct PersonalGoal: Identifiable, Codable, Equatable, Sendable {
    public enum PeriodType: String, Codable, Equatable, Sendable {
        case daily
        case weekly
    }

    public enum Status: String, Codable, Equatable, Sendable {
        case active
        case paused
        case archived
    }

    public let id: String
    public let userId: String
    public let activityTypeCode: String
    public var periodType: PeriodType
    public var targetCount: Int
    public let startDate: DateOnly
    public var endDate: DateOnly?
    public var status: Status
    public var updatedAt: String
}

/// DM035 GoalProgress — Derived read model for a PersonalGoal.
public struct GoalProgress: Equatable, Sendable {
    public let goalId: String
    public let periodStart: DateOnly
    public let periodEnd: DateOnly
    public let actualCount: Int
    public let targetCount: Int
    public let percentComplete: Double
    public let achieved: Bool
}

/// DM036 ActivityPeriodSummary — Derived weekly/monthly/range summary.
public struct ActivityPeriodSummary: Equatable, Sendable {
    public let employeeId: String
    public let rangeStart: DateOnly
    public let rangeEnd: DateOnly
    public let totalEligibleSteps: Int
    public let knownDays: Int
    public let missingDays: Int
    public let missingDates: [DateOnly]
    public let confirmedZeroDays: Int
    public let pendingDays: Int
    public let qualifyingDays: Int
    public let averageStepsPerKnownDay: Int
}

/// DM037 EmployeeDashboard — Composed read model for Home Dashboard.
public struct EmployeeDashboard: Equatable, Sendable {
    public let employee: Employee
    public let profile: UserProfile
    public let agencyName: String
    public let departmentName: String
    public let activityDate: DateOnly
    public let todaySummary: DailyActivitySummary?
    public let dailyThreshold: Int
    public let dailyProgressPercent: Double
    public let dailyGoalAchieved: Bool
    public let recentSevenDays: [DailyActivitySummary]
    public let activeEdition: ProgramEdition?
    public let activeIncentive: IncentiveDefinition?
    public let incentiveProgress: IncentiveProgress?
    public let incentiveQualification: IncentiveQualification?
    public let personalGoal: PersonalGoal?
    public let personalGoalProgress: GoalProgress?
    public let healthConnection: HealthConnection?
    public let syncCoverage: SyncCoverage?
    public let recentAnnouncements: [Announcement]
    public let unreadNotificationCount: Int
}
