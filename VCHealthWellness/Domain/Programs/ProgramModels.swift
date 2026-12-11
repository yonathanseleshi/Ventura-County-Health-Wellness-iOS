import Foundation

public enum ProgramLifecycleStatus: String, Codable, Equatable, Sendable {
    case draft
    case upcoming
    case active
    case closed
    case archived

    public var displayLabel: String {
        switch self {
        case .draft: return "Draft"
        case .upcoming: return "Upcoming"
        case .active: return "Active"
        case .closed: return "Completed"
        case .archived: return "Archived"
        }
    }
}

public enum IncentiveQualificationStatus: String, Codable, Equatable, Sendable {
    case notStarted = "not_started"
    case inProgress = "in_progress"
    case activityRequirementAchieved = "activity_requirement_achieved"
    case pendingVerification = "pending_verification"
    case verifiedQualification = "verified_qualification"
    case finalApproved = "final_approved"

    public var displayLabel: String {
        switch self {
        case .notStarted: return "Not Started"
        case .inProgress: return "In Progress"
        case .activityRequirementAchieved: return "Activity Requirement Achieved"
        case .pendingVerification: return "Pending Verification"
        case .verifiedQualification: return "Verified Qualification"
        case .finalApproved: return "Final Approved"
        }
    }
}

/// DM038 WellnessProgram
public struct WellnessProgram: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let name: String
    public let description: String
    public let programType: String
    public let status: ProgramLifecycleStatus
    public let ownerUnit: String
    public let createdAt: String
    public let updatedAt: String
}

/// DM039 ProgramEdition — Versioned inclusive-date occurrence of a WellnessProgram.
public struct ProgramEdition: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let programId: String
    public let name: String
    public let year: Int
    public let startDate: DateOnly
    public let endDate: DateOnly
    public let totalProgramDays: Int
    public let timezone: String
    public let enrollmentMode: String
    public let eligibilitySummary: String
    public let status: ProgramLifecycleStatus
}

/// DM040 ProgramEligibilityRule
public struct ProgramEligibilityRule: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let editionId: String
    public let ruleVersion: Int
    public let eligibilityType: String
    public let criteriaDescription: String
    public let effectiveFrom: DateOnly
    public let status: String
}

/// DM041 ProgramParticipation
public struct ProgramParticipation: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let employeeId: String
    public let editionId: String
    public let eligibilityStatus: String
    public let enrollmentStatus: String
    public let enrolledAt: String
}

/// DM043 IncentiveRuleVersion — Published rule versions are immutable.
public struct IncentiveRuleVersion: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let incentiveId: String
    public let version: Int
    public let activityTypeCode: String
    public let dailyThreshold: Int
    public let requiredQualifyingDays: Int
    public let effectiveFrom: DateOnly
    public let approvalStatus: String
    public let immutableAfterPublish: Bool
}

/// DM042 IncentiveDefinition
public struct IncentiveDefinition: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let editionId: String
    public let programId: String
    public let name: String
    public let description: String
    public let rewardSummary: String
    public let status: ProgramLifecycleStatus
    public let ruleVersion: IncentiveRuleVersion
}

/// DM044 IncentiveDayEvaluation
public struct IncentiveDayEvaluation: Identifiable, Equatable, Sendable {
    public let id: String
    public let participationId: String
    public let incentiveRuleVersionId: String
    public let activityDate: DateOnly
    public let eligibleCount: Int?
    public let displayState: ActivityCoverageDisplayState
    public let qualifies: Bool
}

/// DM045 IncentiveProgress — Derived read model computed from authoritative rules.
public struct IncentiveProgress: Equatable, Sendable {
    public let employeeId: String
    public let editionId: String
    public let incentiveId: String
    public let ruleVersionNumber: Int
    public let dailyThreshold: Int
    public let qualifyingDays: Int
    public let requiredDays: Int
    public let remainingDays: Int
    public let elapsedProgramDays: Int
    public let programDaysRemaining: Int
    public let missingDays: Int
    public let progressPercent: Double
    public let displayProgressPercent: Double
    public let calculatedAt: DateOnly
    public let isValid: Bool
    public let invalidReason: String?
    public let canReachFromFutureDaysAlone: Bool
    public let illustrativePaceDays: Int
}

/// DM046 IncentiveQualification — Official verification lifecycle separate from derived progress.
public struct IncentiveQualification: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let employeeId: String
    public let editionId: String
    public let incentiveId: String
    public let ruleVersionNumber: Int
    public let status: IncentiveQualificationStatus
    public let qualifyingDaysSnapshot: Int
    public let achievedAt: String?
    public let verifiedAt: String?
    public let verifiedBy: String?
    public let approvedAt: String?
    public let notes: String?
}

public struct ProgramWithEdition: Identifiable, Equatable, Sendable {
    public var id: String { edition.id }
    public let program: WellnessProgram
    public let edition: ProgramEdition
    public let incentive: IncentiveDefinition?
    public let participation: ProgramParticipation?
}
