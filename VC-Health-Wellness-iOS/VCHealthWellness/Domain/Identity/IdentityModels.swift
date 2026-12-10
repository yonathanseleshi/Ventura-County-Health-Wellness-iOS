import Foundation

public enum EmploymentStatus: String, Codable, Equatable, Sendable {
    case active
    case inactive
    case separated
    case onLeave = "on_leave"
}

public enum AccountStatus: String, Codable, Equatable, Sendable {
    case active
    case pendingProvisioning = "pending_provisioning"
    case suspended
    case inactive
}

public enum RoleCode: String, Codable, Equatable, Hashable, Sendable {
    case employee
    case wellnessAdmin = "wellness_admin"
    case supportAdmin = "support_admin"
    case systemAdmin = "system_admin"
}

/// DM001 Employee — Official County employee identity (read-only on mobile).
public struct Employee: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    /// Unique Employee ID (EEID) string preserving leading zeros (e.g., `DEMO-001042`).
    public let employeeNumber: String
    public let username: String
    public let firstName: String
    public let lastName: String
    public let email: String
    public let employmentStatus: EmploymentStatus
    public let directorySource: String
    public let lastVerifiedAt: String
    public let hireDate: DateOnly

    public var fullName: String { "\(firstName) \(lastName)" }
}

/// DM002 UserAccount — Authentication account linked to an Employee.
public struct UserAccount: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let employeeId: String
    public let authIssuer: String
    public let authSubject: String
    public let status: AccountStatus
    public let lastSignInAt: String?
    public let createdAt: String
}

/// DM003 UserProfile — Employee-facing profile preferences distinct from read-only Employee identity.
public struct UserProfile: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let userId: String
    public var displayName: String
    public var bio: String?
    public var preferredPronouns: String?
    public var updatedAt: String
}

/// DM004 OrganizationUnit — County Agency or Department.
public struct OrganizationUnit: Identifiable, Codable, Equatable, Sendable {
    public enum UnitType: String, Codable, Equatable, Sendable {
        case agency
        case department
    }

    public let id: String
    public let name: String
    public let code: String
    public let type: UnitType
    public let parentId: String?
    public let status: String
}

/// DM005 EmployeeOrganizationMembership — Time-aware agency/department affiliation.
public struct EmployeeOrganizationMembership: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let employeeId: String
    public let organizationUnitId: String
    public let departmentUnitId: String
    public let effectiveFrom: DateOnly
    public let effectiveTo: DateOnly?
    public let isPrimary: Bool
}

/// DM006 Role
public struct Role: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let code: RoleCode
    public let name: String
    public let description: String
    public let permissions: [String]
    public let status: String
}

/// DM007 Permission
public struct Permission: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let code: String
    public let resource: String
    public let action: String
    public let description: String
}

/// DM010 UserPreferences
public struct UserPreferences: Codable, Equatable, Sendable {
    public let userId: String
    public var compactDensity: Bool
    public var emailDigestEnabled: Bool
    public var showPersonalGoalOnDashboard: Bool
    public var privacySummaryAcknowledged: Bool
    public var privacyNoticeVersion: String
}

/// DM011 OnboardingProgress — Resumable 9-step native iOS onboarding tracker.
public struct OnboardingProgress: Codable, Equatable, Sendable {
    public let userId: String
    public let flowVersion: String
    public var currentStep: Int
    public var completedSteps: [Int]
    public var completedAt: String?
    public var deferredHealthSetup: Bool

    public static let totalSteps: Int = 9

    public var isCompleted: Bool {
        completedAt != nil
    }
}

/// Development-only demonstration persona model (strictly excluded from production auth contracts).
public struct DemoPersona: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let accessibilityID: String
    public let label: String
    public let subtitle: String
    public let employeeId: String
    public let userId: String
    public let roles: [RoleCode]
    public let description: String
    public let scenarioBadge: String
}
