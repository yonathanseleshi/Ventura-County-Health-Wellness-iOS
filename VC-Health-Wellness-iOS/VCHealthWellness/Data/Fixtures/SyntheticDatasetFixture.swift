import Foundation

/// Centralized, deterministic synthetic dataset aligned with the Ventura County Health & Wellness
/// Angular Web application (simulated baseline: July 15, 2027, America/Los_Angeles).
///
/// Contains ZERO real employee records, credentials, or personal health data.
/// All Employee IDs use the `DEMO-` prefix.
public struct SyntheticDatasetSnapshot: Sendable {
    public let simulatedDate: DateOnly
    public let agencies: [OrganizationUnit]
    public let departments: [OrganizationUnit]
    public let employees: [Employee]
    public let accounts: [UserAccount]
    public var profiles: [UserProfile]
    public let memberships: [EmployeeOrganizationMembership]
    public let roles: [Role]
    public let permissions: [Permission]
    public var preferencesByUser: [String: UserPreferences]
    public var onboardingByUser: [String: OnboardingProgress]
    public let personas: [DemoPersona]
    public var healthConnections: [HealthConnection]
    public var capabilitySnapshots: [HealthCapabilitySnapshot]
    public var activitySources: [ActivitySource]
    public var syncRuns: [SyncRun]
    public var syncCoverages: [SyncCoverage]
    public var syncIssues: [SyncIssue]
    public var dailyActivitiesByEmployee: [String: [DailyActivitySummary]]
    public let activityRevisions: [DailyActivityRevision]
    public var personalGoals: [PersonalGoal]
    public let programs: [WellnessProgram]
    public let editions: [ProgramEdition]
    public let incentives: [IncentiveDefinition]
    public let participations: [ProgramParticipation]
    public let qualifications: [IncentiveQualification]
    public let announcements: [Announcement]
    public var notifications: [NotificationItem]
    public var notificationPreferencesByUser: [String: [NotificationPreference]]
    public let resourceLinks: [ResourceLink]
    public let supportTopics: [SupportTopic]
}

public enum SyntheticDatasetFixture {
    public static let simulatedDate = DateOnly(year: 2027, month: 7, day: 15)!
    public static let simulatedNowIso = "2027-07-15T14:20:00-07:00"
    public static let programTimeZoneName = "America/Los_Angeles"

    public static func create() -> SyntheticDatasetSnapshot {
        let agencies: [OrganizationUnit] = [
            OrganizationUnit(id: "ORG-HCA", name: "Health Care Agency", code: "HCA", type: .agency, parentId: nil, status: "active"),
            OrganizationUnit(id: "ORG-CEO", name: "County Executive Office", code: "CEO", type: .agency, parentId: nil, status: "active"),
            OrganizationUnit(id: "ORG-ITS", name: "Information Technology Services", code: "ITS", type: .agency, parentId: nil, status: "active"),
            OrganizationUnit(id: "ORG-GSA", name: "General Services Agency", code: "GSA", type: .agency, parentId: nil, status: "active"),
            OrganizationUnit(id: "ORG-PWA", name: "Public Works Agency", code: "PWA", type: .agency, parentId: nil, status: "active"),
        ]

        let departments: [OrganizationUnit] = [
            OrganizationUnit(id: "DEPT-HCA-PH", name: "Public Health", code: "HCA-PH", type: .department, parentId: "ORG-HCA", status: "active"),
            OrganizationUnit(id: "DEPT-CEO-WEL", name: "Employee Wellness & Benefits", code: "CEO-WEL", type: .department, parentId: "ORG-CEO", status: "active"),
            OrganizationUnit(id: "DEPT-ITS-APP", name: "Enterprise Applications", code: "ITS-APP", type: .department, parentId: "ORG-ITS", status: "active"),
            OrganizationUnit(id: "DEPT-GSA-PRK", name: "County Parks", code: "GSA-PRK", type: .department, parentId: "ORG-GSA", status: "active"),
            OrganizationUnit(id: "DEPT-PWA-TRN", name: "Roads & Transportation", code: "PWA-TRN", type: .department, parentId: "ORG-PWA", status: "active"),
        ]

        let permissions: [Permission] = [
            Permission(id: "PERM-01", code: "employee.portal.access", resource: "employee_portal", action: "access", description: "Access personal Employee Wellness experience"),
            Permission(id: "PERM-02", code: "admin.portal.access", resource: "admin_portal", action: "access", description: "Access Wellness Administration Web Portal"),
        ]

        let roles: [Role] = [
            Role(id: "ROLE-EMP", code: .employee, name: "County Employee", description: "Standard Ventura County employee accessing personal wellness activity, programs, and rewards.", permissions: ["employee.portal.access"], status: "active"),
            Role(id: "ROLE-WEL-ADMIN", code: .wellnessAdmin, name: "Wellness Program Administrator", description: "Ventura County Wellness Team administrator (uses Employee experience on iOS).", permissions: ["employee.portal.access", "admin.portal.access"], status: "active"),
            Role(id: "ROLE-SYS-ADMIN", code: .systemAdmin, name: "System Administrator", description: "Ventura County IT Services administrator (uses Employee experience on iOS).", permissions: ["employee.portal.access", "admin.portal.access"], status: "active"),
        ]

        let employees: [Employee] = [
            Employee(
                id: "EMP-001",
                employeeNumber: "DEMO-001042",
                username: "m.rivera",
                firstName: "Maria",
                lastName: "Rivera",
                email: "m.rivera@example.venturacounty.demo",
                employmentStatus: .active,
                directorySource: "Ventura County Synthetic Roster (DEMO)",
                lastVerifiedAt: "2027-07-01T08:00:00-07:00",
                hireDate: DateOnly(year: 2021, month: 3, day: 15)!
            ),
            Employee(
                id: "EMP-002",
                employeeNumber: "DEMO-001002",
                username: "d.chen",
                firstName: "David",
                lastName: "Chen",
                email: "d.chen@example.venturacounty.demo",
                employmentStatus: .active,
                directorySource: "Ventura County Synthetic Roster (DEMO)",
                lastVerifiedAt: "2027-07-01T08:00:00-07:00",
                hireDate: DateOnly(year: 2020, month: 6, day: 1)!
            ),
            Employee(
                id: "EMP-003",
                employeeNumber: "DEMO-001003",
                username: "s.patel",
                firstName: "Sarah",
                lastName: "Patel",
                email: "s.patel@example.venturacounty.demo",
                employmentStatus: .active,
                directorySource: "Ventura County Synthetic Roster (DEMO)",
                lastVerifiedAt: "2027-07-01T08:00:00-07:00",
                hireDate: DateOnly(year: 2022, month: 1, day: 10)!
            ),
            Employee(
                id: "EMP-004",
                employeeNumber: "DEMO-001053",
                username: "e.navarro",
                firstName: "Elena",
                lastName: "Navarro",
                email: "e.navarro@example.venturacounty.demo",
                employmentStatus: .active,
                directorySource: "Ventura County Synthetic Roster (DEMO)",
                lastVerifiedAt: "2027-07-10T08:00:00-07:00",
                hireDate: DateOnly(year: 2027, month: 6, day: 15)!
            ),
            Employee(
                id: "EMP-009",
                employeeNumber: "DEMO-001058",
                username: "c.kim",
                firstName: "Carlos",
                lastName: "Kim",
                email: "c.kim@example.venturacounty.demo",
                employmentStatus: .active,
                directorySource: "Ventura County Synthetic Roster (DEMO)",
                lastVerifiedAt: "2027-07-01T08:00:00-07:00",
                hireDate: DateOnly(year: 2023, month: 4, day: 3)!
            ),
        ]

        let accounts: [UserAccount] = [
            UserAccount(id: "USR-001", employeeId: "EMP-001", authIssuer: "mock-vc-auth-demo", authSubject: "sub-demo-001042", status: .active, lastSignInAt: "2027-07-15T08:12:00-07:00", createdAt: "2025-11-10T10:00:00-08:00"),
            UserAccount(id: "USR-002", employeeId: "EMP-002", authIssuer: "mock-vc-auth-demo", authSubject: "sub-demo-001002", status: .active, lastSignInAt: "2027-07-15T08:05:00-07:00", createdAt: "2025-11-10T10:00:00-08:00"),
            UserAccount(id: "USR-003", employeeId: "EMP-003", authIssuer: "mock-vc-auth-demo", authSubject: "sub-demo-001003", status: .active, lastSignInAt: "2027-07-15T07:50:00-07:00", createdAt: "2025-11-10T10:00:00-08:00"),
            UserAccount(id: "USR-004", employeeId: "EMP-004", authIssuer: "mock-vc-auth-demo", authSubject: "sub-demo-001053", status: .active, lastSignInAt: nil, createdAt: "2027-07-10T09:00:00-07:00"),
            UserAccount(id: "USR-009", employeeId: "EMP-009", authIssuer: "mock-vc-auth-demo", authSubject: "sub-demo-001058", status: .active, lastSignInAt: "2027-07-11T17:40:00-07:00", createdAt: "2026-01-05T10:00:00-08:00"),
        ]

        let profiles: [UserProfile] = [
            UserProfile(id: "PROF-001", userId: "USR-001", displayName: "Maria Rivera", bio: "Public Health Analyst enjoying lunchtime walks along the Ventura coast.", preferredPronouns: nil, updatedAt: "2027-06-20T11:30:00-07:00"),
            UserProfile(id: "PROF-002", userId: "USR-002", displayName: "David Chen", bio: "Employee Wellness coordinator supporting County walking initiatives.", preferredPronouns: nil, updatedAt: "2027-06-15T10:00:00-07:00"),
            UserProfile(id: "PROF-003", userId: "USR-003", displayName: "Sarah Patel", bio: "Enterprise Applications engineer in IT Services.", preferredPronouns: nil, updatedAt: "2027-06-18T14:00:00-07:00"),
            UserProfile(id: "PROF-004", userId: "USR-004", displayName: "Elena Navarro", bio: nil, preferredPronouns: nil, updatedAt: "2027-07-10T09:00:00-07:00"),
            UserProfile(id: "PROF-009", userId: "USR-009", displayName: "Carlos Kim", bio: "County Parks field specialist.", preferredPronouns: nil, updatedAt: "2027-06-12T08:30:00-07:00"),
        ]

        let memberships: [EmployeeOrganizationMembership] = [
            EmployeeOrganizationMembership(id: "MEM-001", employeeId: "EMP-001", organizationUnitId: "ORG-HCA", departmentUnitId: "DEPT-HCA-PH", effectiveFrom: DateOnly(year: 2024, month: 1, day: 1)!, effectiveTo: nil, isPrimary: true),
            EmployeeOrganizationMembership(id: "MEM-002", employeeId: "EMP-002", organizationUnitId: "ORG-CEO", departmentUnitId: "DEPT-CEO-WEL", effectiveFrom: DateOnly(year: 2024, month: 1, day: 1)!, effectiveTo: nil, isPrimary: true),
            EmployeeOrganizationMembership(id: "MEM-003", employeeId: "EMP-003", organizationUnitId: "ORG-ITS", departmentUnitId: "DEPT-ITS-APP", effectiveFrom: DateOnly(year: 2024, month: 1, day: 1)!, effectiveTo: nil, isPrimary: true),
            EmployeeOrganizationMembership(id: "MEM-004", employeeId: "EMP-004", organizationUnitId: "ORG-PWA", departmentUnitId: "DEPT-PWA-TRN", effectiveFrom: DateOnly(year: 2027, month: 6, day: 15)!, effectiveTo: nil, isPrimary: true),
            EmployeeOrganizationMembership(id: "MEM-009", employeeId: "EMP-009", organizationUnitId: "ORG-GSA", departmentUnitId: "DEPT-GSA-PRK", effectiveFrom: DateOnly(year: 2024, month: 1, day: 1)!, effectiveTo: nil, isPrimary: true),
        ]

        var preferencesByUser: [String: UserPreferences] = [:]
        var onboardingByUser: [String: OnboardingProgress] = [:]
        var notificationPreferencesByUser: [String: [NotificationPreference]] = [:]

        for account in accounts {
            preferencesByUser[account.id] = UserPreferences(
                userId: account.id,
                compactDensity: false,
                emailDigestEnabled: true,
                showPersonalGoalOnDashboard: true,
                privacySummaryAcknowledged: account.id != "USR-004",
                privacyNoticeVersion: "PROTOTYPE-DRAFT-2027.1"
            )
            onboardingByUser[account.id] = account.id == "USR-004"
                ? OnboardingProgress(
                    userId: account.id,
                    flowVersion: "2027.1",
                    currentStep: 1,
                    completedSteps: [],
                    completedAt: nil,
                    deferredHealthSetup: false
                )
                : OnboardingProgress(
                    userId: account.id,
                    flowVersion: "2027.1",
                    currentStep: 9,
                    completedSteps: [1, 2, 3, 4, 5, 6, 7, 8, 9],
                    completedAt: "2027-01-02T09:00:00-08:00",
                    deferredHealthSetup: false
                )
            notificationPreferencesByUser[account.id] = defaultNotificationPreferences()
        }

        let personas: [DemoPersona] = [
            DemoPersona(
                id: "persona-employee",
                accessibilityID: AccessibilityID.authPersonaEmployee,
                label: "Maria Rivera",
                subtitle: "County Employee · Health Care Agency",
                employeeId: "EMP-001",
                userId: "USR-001",
                roles: [.employee],
                description: "Established employee: 6,420 eligible steps today, 156 of 220 qualifying days, Apple Health synced.",
                scenarioBadge: "Primary Demo"
            ),
            DemoPersona(
                id: "persona-new-employee",
                accessibilityID: AccessibilityID.authPersonaNewEmployee,
                label: "Elena Navarro",
                subtitle: "First-Time Employee · Public Works Agency",
                employeeId: "EMP-004",
                userId: "USR-004",
                roles: [.employee],
                description: "First-time employee requiring resumable 9-step onboarding and Apple Health setup.",
                scenarioBadge: "Onboarding"
            ),
            DemoPersona(
                id: "persona-delayed-sync",
                accessibilityID: AccessibilityID.authPersonaDelayedSync,
                label: "Carlos Kim",
                subtitle: "County Employee · General Services Agency",
                employeeId: "EMP-009",
                userId: "USR-009",
                roles: [.employee],
                description: "Demonstrates delayed synchronization (96+ hours) and missing historical activity recovery.",
                scenarioBadge: "Delayed Sync"
            ),
            DemoPersona(
                id: "persona-wellness-admin",
                accessibilityID: AccessibilityID.authPersonaWellnessAdmin,
                label: "David Chen",
                subtitle: "Wellness Administrator · County Executive Office",
                employeeId: "EMP-002",
                userId: "USR-002",
                roles: [.employee, .wellnessAdmin],
                description: "Wellness Team staff member using the standard employee iOS experience (168/220 qualifying days).",
                scenarioBadge: "Employee View"
            ),
            DemoPersona(
                id: "persona-system-admin",
                accessibilityID: AccessibilityID.authPersonaSystemAdmin,
                label: "Sarah Patel",
                subtitle: "System Administrator · IT Services",
                employeeId: "EMP-003",
                userId: "USR-003",
                roles: [.employee, .wellnessAdmin, .systemAdmin],
                description: "IT Services staff member using the standard employee iOS experience (142/220 qualifying days).",
                scenarioBadge: "Employee View"
            ),
        ]

        let healthConnections: [HealthConnection] = [
            HealthConnection(
                id: "HC-001",
                employeeId: "EMP-001",
                provider: .appleHealthKit,
                mobileAppVersion: "0.1.0-scaffold (iOS)",
                osVersion: "iOS 19.4",
                associationStatus: .connected,
                observedAccessState: .activityReceived,
                syncStatus: .recentlySynced,
                linkedAt: "2026-12-18T10:20:00-08:00",
                lastNativeRetrievalAt: "2027-07-15T14:17:30-07:00",
                lastBackendUploadAt: "2027-07-15T14:18:00-07:00",
                lastBackendValidationAt: "2027-07-15T14:18:15-07:00",
                lastAppRefreshAt: "2027-07-15T14:20:00-07:00",
                pendingLocalBatchCount: 0,
                pendingBackendValidationDays: 1
            ),
            HealthConnection(
                id: "HC-002",
                employeeId: "EMP-002",
                provider: .appleHealthKit,
                mobileAppVersion: "0.1.0-scaffold (iOS)",
                osVersion: "iOS 19.4",
                associationStatus: .connected,
                observedAccessState: .activityReceived,
                syncStatus: .recentlySynced,
                linkedAt: "2026-12-15T09:10:00-08:00",
                lastNativeRetrievalAt: "2027-07-15T13:45:00-07:00",
                lastBackendUploadAt: "2027-07-15T13:45:22-07:00",
                lastBackendValidationAt: "2027-07-15T13:46:00-07:00",
                lastAppRefreshAt: "2027-07-15T14:20:00-07:00",
                pendingLocalBatchCount: 0,
                pendingBackendValidationDays: 0
            ),
            HealthConnection(
                id: "HC-003",
                employeeId: "EMP-003",
                provider: .appleHealthKit,
                mobileAppVersion: "0.1.0-scaffold (iOS)",
                osVersion: "iOS 19.4",
                associationStatus: .connected,
                observedAccessState: .activityReceived,
                syncStatus: .recentlySynced,
                linkedAt: "2026-12-20T11:00:00-08:00",
                lastNativeRetrievalAt: "2027-07-15T12:10:00-07:00",
                lastBackendUploadAt: "2027-07-15T12:10:15-07:00",
                lastBackendValidationAt: "2027-07-15T12:10:40-07:00",
                lastAppRefreshAt: "2027-07-15T14:20:00-07:00",
                pendingLocalBatchCount: 0,
                pendingBackendValidationDays: 0
            ),
            HealthConnection(
                id: "HC-004",
                employeeId: "EMP-004",
                provider: .none,
                mobileAppVersion: "0.1.0-scaffold (iOS)",
                osVersion: "iOS 19.4",
                associationStatus: .setupRequired,
                observedAccessState: .setupRequired,
                syncStatus: .setupRequired,
                linkedAt: nil,
                lastNativeRetrievalAt: nil,
                lastBackendUploadAt: nil,
                lastBackendValidationAt: nil,
                lastAppRefreshAt: "2027-07-15T14:20:00-07:00",
                pendingLocalBatchCount: 0,
                pendingBackendValidationDays: 0
            ),
            HealthConnection(
                id: "HC-009",
                employeeId: "EMP-009",
                provider: .appleHealthKit,
                mobileAppVersion: "0.1.0-scaffold (iOS)",
                osVersion: "iOS 18.6",
                associationStatus: .connected,
                observedAccessState: .activityReceived,
                syncStatus: .syncDelayed,
                linkedAt: "2026-12-28T15:00:00-08:00",
                lastNativeRetrievalAt: "2027-07-11T17:38:00-07:00",
                lastBackendUploadAt: "2027-07-11T17:40:00-07:00",
                lastBackendValidationAt: "2027-07-11T17:41:00-07:00",
                lastAppRefreshAt: "2027-07-15T14:20:00-07:00",
                pendingLocalBatchCount: 2,
                pendingBackendValidationDays: 0
            ),
        ]

        let capabilitySnapshots: [HealthCapabilitySnapshot] = healthConnections.map { conn in
            HealthCapabilitySnapshot(
                id: "CAP-\(conn.employeeId)",
                connectionId: conn.id,
                observedAt: conn.lastNativeRetrievalAt ?? simulatedNowIso,
                availability: conn.provider == .none ? "available" : "available",
                stepAccess: conn.provider == .none ? "not_requested" : "indeterminate_healthkit",
                historyAccess: conn.provider == .none ? "none" : "indeterminate_healthkit",
                backgroundAccess: conn.syncStatus == .syncDelayed ? "restricted" : (conn.provider == .none ? "unknown" : "best_effort_enabled"),
                evidenceNote: conn.provider == .none
                    ? "Apple Health step-count read authorization has not yet been requested on this device."
                    : "Apple HealthKit does not disclose definitive read-authorization grants to apps. Displayed status reflects the most recent observed activity retrieval."
            )
        }

        let activitySources: [ActivitySource] = [
            ActivitySource(id: "SRC-EMP-001-1", connectionId: "HC-001", provider: .appleHealthKit, originatingAppId: "com.apple.health", displayName: "Apple Watch Series 10", sourceType: .watch, eligibilityDisposition: .accepted, lastSeenAt: "2027-07-15T14:17:30-07:00"),
            ActivitySource(id: "SRC-EMP-001-2", connectionId: "HC-001", provider: .appleHealthKit, originatingAppId: "com.apple.health.iphone", displayName: "iPhone Motion & Fitness", sourceType: .phone, eligibilityDisposition: .accepted, lastSeenAt: "2027-07-15T11:05:00-07:00"),
            ActivitySource(id: "SRC-EMP-001-3", connectionId: "HC-001", provider: .appleHealthKit, originatingAppId: "com.garmin.connect.mobile", displayName: "Garmin Connect (via Apple Health)", sourceType: .wearableCompanion, eligibilityDisposition: .reviewRequired, lastSeenAt: "2027-07-12T19:40:00-07:00"),
            ActivitySource(id: "SRC-EMP-002-1", connectionId: "HC-002", provider: .appleHealthKit, originatingAppId: "com.apple.health", displayName: "Apple Watch Ultra 2", sourceType: .watch, eligibilityDisposition: .accepted, lastSeenAt: "2027-07-15T13:45:00-07:00"),
            ActivitySource(id: "SRC-EMP-003-1", connectionId: "HC-003", provider: .appleHealthKit, originatingAppId: "com.apple.health", displayName: "iPhone Motion & Fitness", sourceType: .phone, eligibilityDisposition: .accepted, lastSeenAt: "2027-07-15T12:10:00-07:00"),
            ActivitySource(id: "SRC-EMP-009-1", connectionId: "HC-009", provider: .appleHealthKit, originatingAppId: "com.apple.health", displayName: "iPhone Motion & Fitness", sourceType: .phone, eligibilityDisposition: .accepted, lastSeenAt: "2027-07-11T17:38:00-07:00"),
        ]

        let syncRuns: [SyncRun] = [
            SyncRun(
                id: "SYNC-EMP-001-01",
                connectionId: "HC-001",
                employeeId: "EMP-001",
                mode: .incremental,
                requestedStart: DateOnly(year: 2027, month: 7, day: 14)!,
                requestedEnd: simulatedDate,
                status: .succeeded,
                startedAt: "2027-07-15T14:17:30-07:00",
                completedAt: "2027-07-15T14:18:00-07:00",
                retrievedCount: 28,
                acceptedCount: 28,
                rejectedManualCount: 0,
                errorCode: nil,
                isSyntheticDemoRun: true
            ),
            SyncRun(
                id: "SYNC-EMP-001-02",
                connectionId: "HC-001",
                employeeId: "EMP-001",
                mode: .recovery,
                requestedStart: DateOnly(year: 2027, month: 6, day: 1)!,
                requestedEnd: DateOnly(year: 2027, month: 6, day: 22)!,
                status: .succeeded,
                startedAt: "2027-06-22T09:12:00-07:00",
                completedAt: "2027-06-22T09:14:00-07:00",
                retrievedCount: 194,
                acceptedCount: 192,
                rejectedManualCount: 2,
                errorCode: nil,
                isSyntheticDemoRun: true
            ),
            SyncRun(
                id: "SYNC-EMP-001-03",
                connectionId: "HC-001",
                employeeId: "EMP-001",
                mode: .initialBackfill,
                requestedStart: DateOnly(year: 2026, month: 1, day: 1)!,
                requestedEnd: DateOnly(year: 2026, month: 12, day: 31)!,
                status: .succeeded,
                startedAt: "2027-01-02T09:05:00-08:00",
                completedAt: "2027-01-02T09:08:00-08:00",
                retrievedCount: 365,
                acceptedCount: 365,
                rejectedManualCount: 0,
                errorCode: nil,
                isSyntheticDemoRun: true
            ),
            SyncRun(
                id: "SYNC-EMP-009-01",
                connectionId: "HC-009",
                employeeId: "EMP-009",
                mode: .background,
                requestedStart: DateOnly(year: 2027, month: 7, day: 11)!,
                requestedEnd: simulatedDate,
                status: .failed,
                startedAt: "2027-07-13T10:00:00-07:00",
                completedAt: nil,
                retrievedCount: 0,
                acceptedCount: 0,
                rejectedManualCount: 0,
                errorCode: "SYNC_TIMEOUT_MOBILE",
                isSyntheticDemoRun: true
            ),
        ]

        // Generate daily activity summaries deterministically
        let mariaDaily = buildMariaRiveraDailyRecords()
        let davidDaily = buildStandardEmployeeDailyRecords(employeeId: "EMP-002", targetQualifying: 168, todaySteps: 7840, missingDates: [])
        let sarahDaily = buildStandardEmployeeDailyRecords(employeeId: "EMP-003", targetQualifying: 142, todaySteps: 5310, missingDates: [DateOnly(year: 2027, month: 7, day: 6)!])
        let elenaDaily: [DailyActivitySummary] = []
        let carlosMissing: Set<DateOnly> = [
            DateOnly(year: 2027, month: 7, day: 15)!,
            DateOnly(year: 2027, month: 7, day: 14)!,
            DateOnly(year: 2027, month: 7, day: 13)!,
            DateOnly(year: 2027, month: 7, day: 12)!,
            DateOnly(year: 2027, month: 6, day: 28)!,
            DateOnly(year: 2027, month: 6, day: 27)!,
        ]
        let carlosDaily = buildStandardEmployeeDailyRecords(employeeId: "EMP-009", targetQualifying: 118, todaySteps: nil, missingDates: carlosMissing)

        let dailyActivitiesByEmployee: [String: [DailyActivitySummary]] = [
            "EMP-001": mariaDaily,
            "EMP-002": davidDaily,
            "EMP-003": sarahDaily,
            "EMP-004": elenaDaily,
            "EMP-009": carlosDaily,
        ]

        let syncCoverages: [SyncCoverage] = [
            SyncCoverage(
                connectionId: "HC-001",
                requestedRangeStart: DateOnly(year: 2026, month: 7, day: 16)!,
                requestedRangeEnd: simulatedDate,
                coveredDays: 363,
                missingDaysCount: 2,
                missingDates: [DateOnly(year: 2027, month: 6, day: 18)!, DateOnly(year: 2027, month: 7, day: 11)!],
                lastRecoveryAt: "2027-06-22T09:14:00-07:00",
                historicalDaysAvailable: 365
            ),
            SyncCoverage(
                connectionId: "HC-002",
                requestedRangeStart: DateOnly(year: 2026, month: 7, day: 16)!,
                requestedRangeEnd: simulatedDate,
                coveredDays: 365,
                missingDaysCount: 0,
                missingDates: [],
                lastRecoveryAt: "2027-06-15T10:00:00-07:00",
                historicalDaysAvailable: 365
            ),
            SyncCoverage(
                connectionId: "HC-003",
                requestedRangeStart: DateOnly(year: 2026, month: 7, day: 16)!,
                requestedRangeEnd: simulatedDate,
                coveredDays: 364,
                missingDaysCount: 1,
                missingDates: [DateOnly(year: 2027, month: 7, day: 6)!],
                lastRecoveryAt: "2027-06-18T14:00:00-07:00",
                historicalDaysAvailable: 365
            ),
            SyncCoverage(
                connectionId: "HC-004",
                requestedRangeStart: DateOnly(year: 2026, month: 7, day: 16)!,
                requestedRangeEnd: simulatedDate,
                coveredDays: 0,
                missingDaysCount: 0,
                missingDates: [],
                lastRecoveryAt: nil,
                historicalDaysAvailable: 0
            ),
            SyncCoverage(
                connectionId: "HC-009",
                requestedRangeStart: DateOnly(year: 2026, month: 7, day: 16)!,
                requestedRangeEnd: simulatedDate,
                coveredDays: 359,
                missingDaysCount: 6,
                missingDates: Array(carlosMissing).sorted(),
                lastRecoveryAt: "2027-05-10T09:00:00-07:00",
                historicalDaysAvailable: 365
            ),
        ]

        let syncIssues: [SyncIssue] = [
            SyncIssue(
                id: "ISSUE-EMP-009",
                connectionId: "HC-009",
                employeeId: "EMP-009",
                syncRunId: "SYNC-EMP-009-01",
                category: "background_delayed",
                severity: "warning",
                status: "open",
                occurredAt: "2027-07-13T10:00:00-07:00",
                resolvedAt: nil,
                sanitizedDetails: "No new activity batches have been synchronized in the past 96 hours. Two local batches are pending upload.",
                recommendedAction: "Tap Sync Now or run Historical Activity Recovery to synchronize missing days from Apple Health."
            )
        ]

        let activityRevisions: [DailyActivityRevision] = [
            DailyActivityRevision(
                id: "REV-001",
                dailySummaryId: "DAS-EMP-001-2027-06-05",
                revision: 2,
                previousEligibleCount: 6250,
                newEligibleCount: 4750,
                reason: "Automatic validation excluded 1,500 manually entered steps reported in Apple Health metadata.",
                policyVersion: "VAL-2027.1",
                calculatedAt: "2027-06-06T03:12:00-07:00"
            )
        ]

        let personalGoals: [PersonalGoal] = [
            PersonalGoal(id: "PG-001", userId: "USR-001", activityTypeCode: "steps", periodType: .daily, targetCount: 7500, startDate: DateOnly(year: 2027, month: 5, day: 1)!, endDate: nil, status: .active, updatedAt: "2027-06-01T08:00:00-07:00"),
            PersonalGoal(id: "PG-002", userId: "USR-002", activityTypeCode: "steps", periodType: .daily, targetCount: 8000, startDate: DateOnly(year: 2027, month: 1, day: 15)!, endDate: nil, status: .active, updatedAt: "2027-04-10T09:00:00-07:00"),
            PersonalGoal(id: "PG-003", userId: "USR-003", activityTypeCode: "steps", periodType: .daily, targetCount: 6000, startDate: DateOnly(year: 2027, month: 2, day: 1)!, endDate: nil, status: .active, updatedAt: "2027-05-12T10:00:00-07:00"),
        ]

        let programs: [WellnessProgram] = [
            WellnessProgram(
                id: "PROG-2027-STEP",
                name: "2027 Wellness Incentive",
                description: "Annual Ventura County employee step-based wellness incentive program encouraging consistent daily physical activity between January 1 and September 30, 2027.",
                programType: "step_incentive",
                status: .active,
                ownerUnit: "Ventura County Wellness Team",
                createdAt: "2026-10-15T09:00:00-07:00",
                updatedAt: "2027-01-01T00:00:00-08:00"
            ),
            WellnessProgram(
                id: "PROG-2027-FALL",
                name: "2027 Autumn Active Trails Campaign",
                description: "Seasonal County-wide walking awareness campaign encouraging employees to explore Ventura County parks and coastal trails during October and November.",
                programType: "seasonal_campaign",
                status: .upcoming,
                ownerUnit: "Ventura County Wellness Team",
                createdAt: "2027-06-10T10:30:00-07:00",
                updatedAt: "2027-07-05T14:00:00-07:00"
            ),
            WellnessProgram(
                id: "PROG-2026-STEP",
                name: "2026 Wellness Incentive (Historical)",
                description: "Completed 2026 annual step incentive program retained for historical employee qualification records and verification demonstrations.",
                programType: "step_incentive",
                status: .closed,
                ownerUnit: "Ventura County Wellness Team",
                createdAt: "2025-11-01T09:00:00-08:00",
                updatedAt: "2026-10-20T16:00:00-07:00"
            ),
        ]

        let editions: [ProgramEdition] = [
            ProgramEdition(
                id: "ED-2027-STEP",
                programId: "PROG-2027-STEP",
                name: "2027 Wellness Incentive",
                year: 2027,
                startDate: DateOnly(year: 2027, month: 1, day: 1)!,
                endDate: DateOnly(year: 2027, month: 9, day: 30)!,
                totalProgramDays: 273,
                timezone: programTimeZoneName,
                enrollmentMode: "automatic_all_eligible",
                eligibilitySummary: "All Ventura County employees",
                status: .active
            ),
            ProgramEdition(
                id: "ED-2027-FALL",
                programId: "PROG-2027-FALL",
                name: "2027 Autumn Active Trails",
                year: 2027,
                startDate: DateOnly(year: 2027, month: 10, day: 1)!,
                endDate: DateOnly(year: 2027, month: 11, day: 30)!,
                totalProgramDays: 61,
                timezone: programTimeZoneName,
                enrollmentMode: "employee_opt_in_demo",
                eligibilitySummary: "All Ventura County employees (demonstration opt-in)",
                status: .upcoming
            ),
            ProgramEdition(
                id: "ED-2026-STEP",
                programId: "PROG-2026-STEP",
                name: "2026 Wellness Incentive",
                year: 2026,
                startDate: DateOnly(year: 2026, month: 1, day: 1)!,
                endDate: DateOnly(year: 2026, month: 9, day: 30)!,
                totalProgramDays: 273,
                timezone: programTimeZoneName,
                enrollmentMode: "automatic_all_eligible",
                eligibilitySummary: "All Ventura County employees",
                status: .closed
            ),
        ]

        let incentives: [IncentiveDefinition] = [
            IncentiveDefinition(
                id: "INC-2027-STEP",
                editionId: "ED-2027-STEP",
                programId: "PROG-2027-STEP",
                name: "2027 Step Incentive Qualification",
                description: "Complete at least 220 qualifying days of 5,000 or more eligible steps between January 1, 2027 and September 30, 2027 (273 inclusive days).",
                rewardSummary: "Qualification for the 2027 County Wellness Incentive (subject to official Wellness Team verification; financial distribution is handled separately outside this platform).",
                status: .active,
                ruleVersion: IncentiveRuleVersion(
                    id: "RULE-2027-V1",
                    incentiveId: "INC-2027-STEP",
                    version: 1,
                    activityTypeCode: "steps",
                    dailyThreshold: 5000,
                    requiredQualifyingDays: 220,
                    effectiveFrom: DateOnly(year: 2027, month: 1, day: 1)!,
                    approvalStatus: "published",
                    immutableAfterPublish: true
                )
            ),
            IncentiveDefinition(
                id: "INC-2026-STEP",
                editionId: "ED-2026-STEP",
                programId: "PROG-2026-STEP",
                name: "2026 Step Incentive Qualification",
                description: "Completed 2026 annual step incentive requiring 220 qualifying days of 5,000+ eligible steps.",
                rewardSummary: "2026 County Wellness Incentive verified qualification record.",
                status: .closed,
                ruleVersion: IncentiveRuleVersion(
                    id: "RULE-2026-V1",
                    incentiveId: "INC-2026-STEP",
                    version: 1,
                    activityTypeCode: "steps",
                    dailyThreshold: 5000,
                    requiredQualifyingDays: 220,
                    effectiveFrom: DateOnly(year: 2026, month: 1, day: 1)!,
                    approvalStatus: "published",
                    immutableAfterPublish: true
                )
            ),
        ]

        var participations: [ProgramParticipation] = []
        var qualifications: [IncentiveQualification] = []

        for emp in employees {
            participations.append(
                ProgramParticipation(
                    id: "PART-2027-\(emp.id)",
                    employeeId: emp.id,
                    editionId: "ED-2027-STEP",
                    eligibilityStatus: "eligible",
                    enrollmentStatus: "enrolled",
                    enrolledAt: "2027-01-01T00:00:00-08:00"
                )
            )
            let recs = dailyActivitiesByEmployee[emp.id] ?? []
            let qCount = ActivityIncentiveRules.countDistinctQualifyingDates(
                records: recs,
                startDate: DateOnly(year: 2027, month: 1, day: 1)!,
                endDate: DateOnly(year: 2027, month: 9, day: 30)!,
                evaluationDate: simulatedDate,
                threshold: 5000
            ).count
            qualifications.append(
                IncentiveQualification(
                    id: "QUAL-2027-\(emp.id)",
                    employeeId: emp.id,
                    editionId: "ED-2027-STEP",
                    incentiveId: "INC-2027-STEP",
                    ruleVersionNumber: 1,
                    status: qCount == 0 ? .notStarted : .inProgress,
                    qualifyingDaysSnapshot: qCount,
                    achievedAt: nil,
                    verifiedAt: nil,
                    verifiedBy: nil,
                    approvedAt: nil,
                    notes: nil
                )
            )

            if emp.id != "EMP-004" {
                let histDays = emp.id == "EMP-001" ? 228 : (emp.id == "EMP-002" ? 235 : 221)
                participations.append(
                    ProgramParticipation(
                        id: "PART-2026-\(emp.id)",
                        employeeId: emp.id,
                        editionId: "ED-2026-STEP",
                        eligibilityStatus: "eligible",
                        enrollmentStatus: "completed",
                        enrolledAt: "2026-01-01T00:00:00-08:00"
                    )
                )
                qualifications.append(
                    IncentiveQualification(
                        id: "QUAL-2026-\(emp.id)",
                        employeeId: emp.id,
                        editionId: "ED-2026-STEP",
                        incentiveId: "INC-2026-STEP",
                        ruleVersionNumber: 1,
                        status: .verifiedQualification,
                        qualifyingDaysSnapshot: histDays,
                        achievedAt: "2026-09-12T23:55:00-07:00",
                        verifiedAt: "2026-10-14T15:00:00-07:00",
                        verifiedBy: "David Chen (Wellness Admin)",
                        approvedAt: nil,
                        notes: "Historical 2026 demonstration program record."
                    )
                )
            }
        }

        let announcements: [Announcement] = [
            Announcement(
                id: "ANN-001",
                title: "Mid-Summer Checkpoint: 77 Program Days Remaining in the 2027 Wellness Incentive",
                summary: "Review your qualifying-day progress and verify your Apple Health sync before August.",
                body: "As of July 15, 2027, there are 77 calendar days remaining through September 30, 2027 to reach 220 qualifying days of 5,000+ eligible steps.\n\nIf you recently changed phones or noticed missing days on your Activity Calendar, open Health Connections to run Historical Activity Recovery. The iOS app supports up to 365 days of historical retrieval where authorized and available in Apple Health.",
                authorName: "Ventura County Wellness Team",
                authorId: "USR-002",
                editionId: "ED-2027-STEP",
                editionName: "2027 Wellness Incentive",
                audienceType: .allEmployees,
                audienceAgencyId: nil,
                audienceLabel: "All Ventura County Employees",
                status: .published,
                publishAt: "2027-07-14T09:00:00-07:00",
                expiresAt: "2027-09-30T23:59:00-07:00",
                updatedAt: "2027-07-14T09:00:00-07:00"
            ),
            Announcement(
                id: "ANN-002",
                title: "Apple Health & Wearable Sync Guidance for iOS Employees",
                summary: "Ensure your Apple Watch or compatible wearable companion app writes steps into Apple Health.",
                body: "Your Ventura County Health & Wellness iOS app reads step-count activity directly from Apple Health. If you use a compatible third-party wearable, confirm that its companion app is authorized to write Steps into Apple Health.\n\nManually entered steps in Apple Health are excluded from official Wellness Incentive qualification.",
                authorName: "Ventura County Wellness Team",
                authorId: "USR-002",
                editionId: "ED-2027-STEP",
                editionName: "2027 Wellness Incentive",
                audienceType: .allEmployees,
                audienceAgencyId: nil,
                audienceLabel: "All Ventura County Employees",
                status: .published,
                publishAt: "2027-07-06T10:15:00-07:00",
                expiresAt: nil,
                updatedAt: "2027-07-06T10:15:00-07:00"
            ),
            Announcement(
                id: "ANN-003",
                title: "Upcoming: 2027 Autumn Active Trails Campaign Opens October 1",
                summary: "Stay active after the annual step incentive closes with our County parks walking campaign.",
                body: "Following the close of the 2027 Wellness Incentive on September 30, employees will be invited to join the 2027 Autumn Active Trails Campaign.\n\nWatch Wellness Programs for participation details and County park walking meetups.",
                authorName: "Ventura County Wellness Team",
                authorId: "USR-002",
                editionId: "ED-2027-FALL",
                editionName: "2027 Autumn Active Trails",
                audienceType: .allEmployees,
                audienceAgencyId: nil,
                audienceLabel: "All Ventura County Employees",
                status: .published,
                publishAt: "2027-07-01T08:00:00-07:00",
                expiresAt: "2027-11-30T23:59:00-07:00",
                updatedAt: "2027-07-01T08:00:00-07:00"
            ),
            Announcement(
                id: "ANN-004",
                title: "Draft: September Verification & Final Synchronization Reminder",
                summary: "Unpublished draft announcement that must remain hidden from employees.",
                body: "Draft notice scheduled for late August reminding employees to complete their final synchronization.",
                authorName: "David Chen",
                authorId: "USR-002",
                editionId: "ED-2027-STEP",
                editionName: "2027 Wellness Incentive",
                audienceType: .programParticipants,
                audienceAgencyId: nil,
                audienceLabel: "2027 Program Participants",
                status: .draft,
                publishAt: "2027-08-25T09:00:00-07:00",
                expiresAt: "2027-10-15T23:59:00-07:00",
                updatedAt: "2027-07-12T16:20:00-07:00"
            ),
            Announcement(
                id: "ANN-005",
                title: "IT Services Internal Maintenance Notice (Restricted Agency)",
                summary: "Agency-specific announcement restricted to Information Technology Services.",
                body: "Scheduled IT Services staff briefing for Enterprise Applications.",
                authorName: "Sarah Patel",
                authorId: "USR-003",
                editionId: nil,
                editionName: nil,
                audienceType: .specificAgency,
                audienceAgencyId: "ORG-ITS",
                audienceLabel: "Information Technology Services",
                status: .published,
                publishAt: "2027-07-10T09:00:00-07:00",
                expiresAt: "2027-08-01T23:59:00-07:00",
                updatedAt: "2027-07-10T09:00:00-07:00"
            ),
        ]

        let notifications: [NotificationItem] = [
            NotificationItem(
                id: "NOTIF-001",
                userId: "USR-001",
                category: .dailyGoal,
                title: "Daily step goal achieved (6,420 steps)",
                body: "You have reached today's 5,000-step requirement. Your 2027 Wellness Incentive total is now 156 of 220 qualifying days.",
                destinationRoute: "activity",
                createdAt: "2027-07-15T14:19:00-07:00",
                readAt: nil
            ),
            NotificationItem(
                id: "NOTIF-002",
                userId: "USR-001",
                category: .missingActivity,
                title: "Missing activity data detected for July 11, 2027",
                body: "No synchronized step records were received for Sunday, July 11. Open Health Connections to check for un-synced Apple Health activity.",
                destinationRoute: "activity/2027-07-11",
                createdAt: "2027-07-13T09:00:00-07:00",
                readAt: nil
            ),
            NotificationItem(
                id: "NOTIF-003",
                userId: "USR-001",
                category: .announcement,
                title: "New Announcement: Mid-Summer Checkpoint",
                body: "77 program days remain in the 2027 Wellness Incentive. Review your progress and Apple Health sync status.",
                destinationRoute: "announcements/ANN-001",
                createdAt: "2027-07-14T09:05:00-07:00",
                readAt: nil
            ),
            NotificationItem(
                id: "NOTIF-004",
                userId: "USR-001",
                category: .incentiveProgress,
                title: "Milestone reached: 150 qualifying days",
                body: "Congratulations on completing 150 qualifying days in the 2027 Wellness Incentive. Keep going toward 220 days!",
                destinationRoute: "rewards",
                createdAt: "2027-07-07T18:10:00-07:00",
                readAt: "2027-07-08T08:45:00-07:00"
            ),
            NotificationItem(
                id: "NOTIF-009",
                userId: "USR-009",
                category: .syncAlert,
                title: "Synchronization delayed for 96+ hours",
                body: "Open Health Connections and tap Sync Now to upload recent Apple Health step activity.",
                destinationRoute: "health-connections",
                createdAt: "2027-07-14T10:00:00-07:00",
                readAt: nil
            ),
        ]

        let resourceLinks: [ResourceLink] = [
            ResourceLink(id: "RES-001", label: "Ventura County Wellness Portal", description: "Official County of Ventura employee wellness website featuring programs, events, nutrition, and well-being resources.", urlString: "https://wellness.venturacounty.gov/", category: "Official Portal", isExternal: true),
            ResourceLink(id: "RES-002", label: "Employee Assistance Program (EAP)", description: "Confidential counseling, mental health support, and work-life resources available through County benefits.", urlString: "https://wellness.venturacounty.gov/", category: "Benefits", isExternal: true),
            ResourceLink(id: "RES-003", label: "Ventura County Parks & Walking Trails", description: "Explore regional County parks, coastal paths, and community walking routes across Ventura County.", urlString: "https://wellness.venturacounty.gov/", category: "Active Living", isExternal: true),
        ]

        let supportTopics: [SupportTopic] = [
            SupportTopic(id: "SUP-START", category: "Getting Started", title: "How the 2027 Wellness Incentive Works", summary: "220 qualifying days of 5,000+ eligible steps between Jan 1 and Sep 30, 2027.", body: "All Ventura County employees are eligible for the 2027 Wellness Incentive (January 1 through September 30, 2027 — 273 inclusive calendar days). To satisfy the activity requirement, record at least 5,000 validated eligible steps on 220 distinct calendar days. Final incentive verification is completed by the Ventura County Wellness Team.", isPlaceholderGuidance: false),
            SupportTopic(id: "SUP-HK", category: "Apple Health Setup", title: "Connecting Apple Health (Read-Only)", summary: "Step-by-step instructions to authorize step-count reading.", body: "1. Open Health Connections from Home, Activity, or More.\n2. Tap Connect Apple Health to view the native iOS permission sheet.\n3. Enable read access for Steps only.\n4. To review or change permissions later, open the iOS Health app > Profile > Apps > Ventura County Health & Wellness.\n\nNote: Apple Health does not disclose whether read access was granted. If no steps appear, verify Steps read access is turned on in the Health app.", isPlaceholderGuidance: false),
            SupportTopic(id: "SUP-WEARABLE", category: "Wearable Guidance", title: "Using Apple Watch & Compatible Wearables", summary: "How wearable companion apps flow into Apple Health.", body: "Apple Watch records steps automatically into Apple Health.\n\nFor compatible third-party wearables (such as Garmin or Fitbit companion apps, subject to County validation), configure the companion app to write Steps into Apple Health. [Placeholder: County-validated device-specific setup guides will be published prior to production rollout.]", isPlaceholderGuidance: true),
            SupportTopic(id: "SUP-SYNC", category: "Synchronization Troubleshooting", title: "Fixing Delayed or Failed Synchronization", summary: "Recovering pending uploads and refreshing Apple Health data.", body: "Background delivery on iOS is best-effort and managed by the operating system. If your dashboard has not updated recently:\n1. Open this app in the foreground.\n2. Navigate to Health Connections and tap Sync Now.\n3. Ensure your iPhone has network connectivity.\n4. If recent days are missing, run Retrieve Historical Activity.", isPlaceholderGuidance: false),
            SupportTopic(id: "SUP-MISSING", category: "Missing Activity", title: "Understanding Missing vs. Confirmed Zero Days", summary: "Why some dates appear as Missing Data or Excluded Manual Activity.", body: "Missing Data indicates no step records have been synchronized for that calendar day yet — it is never assumed to be zero. Confirmed Zero indicates a connected source reported zero activity for that day. Manually entered steps in Apple Health are excluded from official incentive qualification per County policy.", isPlaceholderGuidance: false),
            SupportTopic(id: "SUP-HIST", category: "Historical Sync", title: "365-Day Historical Activity Recovery", summary: "Retrieving past step records after changing phones or reinstalling.", body: "If you reinstall the app or upgrade your iPhone, use Retrieve Historical Activity in Health Connections to query up to 365 days of available Apple Health step history. Actual coverage depends on records stored in Apple Health and user authorization.", isPlaceholderGuidance: false),
            SupportTopic(id: "SUP-CONTACT", category: "Wellness Team Support", title: "Contacting County Wellness Support", summary: "Official support channels (placeholder pending production rollout).", body: "[Placeholder: Official Ventura County Wellness Team support email, phone number, and service-desk portal link will be configured prior to production release. Visit https://wellness.venturacounty.gov/ for current County wellness information.]", isPlaceholderGuidance: true),
        ]

        return SyntheticDatasetSnapshot(
            simulatedDate: simulatedDate,
            agencies: agencies,
            departments: departments,
            employees: employees,
            accounts: accounts,
            profiles: profiles,
            memberships: memberships,
            roles: roles,
            permissions: permissions,
            preferencesByUser: preferencesByUser,
            onboardingByUser: onboardingByUser,
            personas: personas,
            healthConnections: healthConnections,
            capabilitySnapshots: capabilitySnapshots,
            activitySources: activitySources,
            syncRuns: syncRuns,
            syncCoverages: syncCoverages,
            syncIssues: syncIssues,
            dailyActivitiesByEmployee: dailyActivitiesByEmployee,
            activityRevisions: activityRevisions,
            personalGoals: personalGoals,
            programs: programs,
            editions: editions,
            incentives: incentives,
            participations: participations,
            qualifications: qualifications,
            announcements: announcements,
            notifications: notifications,
            notificationPreferencesByUser: notificationPreferencesByUser,
            resourceLinks: resourceLinks,
            supportTopics: supportTopics
        )
    }

    // MARK: - Deterministic Daily Generators

    /// Builds Maria Rivera's exact 2027 dataset (Jan 1 – Jul 15, 2027 = 196 elapsed days):
    /// - Today (2027-07-15): 6,420 eligible steps
    /// - Exactly 156 validated qualifying days (>= 5,000 steps)
    /// - Special state days matching the Angular Web reference fixture.
    private static func buildMariaRiveraDailyRecords() -> [DailyActivitySummary] {
        let dates = DateOnly.enumerateInclusive(
            from: DateOnly(year: 2027, month: 1, day: 1)!,
            to: simulatedDate
        )

        struct SpecialSpec {
            let recorded: Int?
            let eligible: Int?
            let excludedManual: Int
            let coverage: ActivityCoverageStatus
            let validation: ActivityValidationStatus
            let source: String?
        }

        let specialDays: [String: SpecialSpec] = [
            "2027-07-15": SpecialSpec(recorded: 6420, eligible: 6420, excludedManual: 0, coverage: .reported, validation: .validated, source: "Apple Watch Series 10 (Apple Health)"),
            "2027-07-14": SpecialSpec(recorded: 7890, eligible: 7890, excludedManual: 0, coverage: .reported, validation: .validated, source: "Apple Watch Series 10 (Apple Health)"),
            "2027-07-13": SpecialSpec(recorded: 5640, eligible: 5640, excludedManual: 0, coverage: .reported, validation: .validated, source: "Apple Watch Series 10 (Apple Health)"),
            "2027-07-12": SpecialSpec(recorded: 5410, eligible: nil, excludedManual: 0, coverage: .reported, validation: .pendingValidation, source: "Garmin Connect (pending overlap reconciliation)"),
            "2027-07-11": SpecialSpec(recorded: nil, eligible: nil, excludedManual: 0, coverage: .missing, validation: .unresolved, source: nil),
            "2027-07-10": SpecialSpec(recorded: 4210, eligible: 4210, excludedManual: 0, coverage: .reported, validation: .validated, source: "iPhone Motion (Apple Health)"),
            "2027-07-09": SpecialSpec(recorded: 8150, eligible: 8150, excludedManual: 0, coverage: .reported, validation: .validated, source: "Apple Watch Series 10 (Apple Health)"),
            "2027-07-03": SpecialSpec(recorded: 0, eligible: 0, excludedManual: 0, coverage: .confirmedZero, validation: .validated, source: "Apple Watch Series 10 (confirmed stationary)"),
            "2027-06-18": SpecialSpec(recorded: nil, eligible: nil, excludedManual: 0, coverage: .missing, validation: .unresolved, source: nil),
            "2027-06-05": SpecialSpec(recorded: 6250, eligible: 4750, excludedManual: 1500, coverage: .reported, validation: .validated, source: "Apple Health (1,500 manually entered steps excluded)"),
            "2027-05-22": SpecialSpec(recorded: 0, eligible: 0, excludedManual: 0, coverage: .confirmedZero, validation: .validated, source: "Apple Watch Series 10 (confirmed zero steps)"),
        ]

        // 4 special qualifying days (07-15, 07-14, 07-13, 07-09) + 7 special non-qualifying days = 11 special days.
        // Remaining 185 days: need 152 qualifying + 33 below-threshold = 156 total qualifying days.
        let remainingDates = dates.filter { specialDays[$0.isoString] == nil }
        var nonQualifyingIndices = Set<Int>()
        for k in 0..<33 {
            let idx = min((k * 185) / 33 + 1, remainingDates.count - 1)
            nonQualifyingIndices.insert(idx)
        }
        var fallback = 0
        while nonQualifyingIndices.count < 33 {
            nonQualifyingIndices.insert(fallback)
            fallback += 1
        }
        let remainingNonQualDates = Set(nonQualifyingIndices.map { remainingDates[$0] })

        var records: [DailyActivitySummary] = []
        records.reserveCapacity(dates.count)

        for (index, date) in dates.enumerated() {
            if let spec = specialDays[date.isoString] {
                records.append(
                    DailyActivitySummary(
                        id: "DAS-EMP-001-\(date.isoString)",
                        employeeId: "EMP-001",
                        activityTypeCode: "steps",
                        activityDate: date,
                        timezone: programTimeZoneName,
                        recordedCount: spec.recorded,
                        eligibleCount: spec.eligible,
                        excludedManualCount: spec.excludedManual,
                        coverageStatus: spec.coverage,
                        validationStatus: spec.validation,
                        sourceSummary: spec.source,
                        calculationVersion: "v1.0-demo",
                        calculatedAt: "\(date.isoString)T23:55:00-07:00",
                        lastSyncAt: spec.coverage == .missing ? nil : "2027-07-15T14:18:00-07:00"
                    )
                )
            } else if remainingNonQualDates.contains(date) {
                let steps = 2400 + ((index * 373) % 2300) // 2,400–4,699
                records.append(
                    DailyActivitySummary(
                        id: "DAS-EMP-001-\(date.isoString)",
                        employeeId: "EMP-001",
                        activityTypeCode: "steps",
                        activityDate: date,
                        timezone: programTimeZoneName,
                        recordedCount: steps,
                        eligibleCount: steps,
                        excludedManualCount: 0,
                        coverageStatus: .reported,
                        validationStatus: .validated,
                        sourceSummary: "iPhone Motion (Apple Health)",
                        calculationVersion: "v1.0-demo",
                        calculatedAt: "\(date.isoString)T23:55:00-07:00",
                        lastSyncAt: "2027-07-15T14:18:00-07:00"
                    )
                )
            } else {
                let steps = 5250 + ((index * 617) % 4900) // 5,250–10,149
                records.append(
                    DailyActivitySummary(
                        id: "DAS-EMP-001-\(date.isoString)",
                        employeeId: "EMP-001",
                        activityTypeCode: "steps",
                        activityDate: date,
                        timezone: programTimeZoneName,
                        recordedCount: steps,
                        eligibleCount: steps,
                        excludedManualCount: 0,
                        coverageStatus: .reported,
                        validationStatus: .validated,
                        sourceSummary: "Apple Watch Series 10 (Apple Health)",
                        calculationVersion: "v1.0-demo",
                        calculatedAt: "\(date.isoString)T23:55:00-07:00",
                        lastSyncAt: "2027-07-15T14:18:00-07:00"
                    )
                )
            }
        }
        return records
    }

    private static func buildStandardEmployeeDailyRecords(
        employeeId: String,
        targetQualifying: Int,
        todaySteps: Int?,
        missingDates: Set<DateOnly>
    ) -> [DailyActivitySummary] {
        let dates = DateOnly.enumerateInclusive(
            from: DateOnly(year: 2027, month: 1, day: 1)!,
            to: simulatedDate
        )
        var qualifyingRemaining = targetQualifying
        if let todaySteps, todaySteps >= 5000, !missingDates.contains(simulatedDate) {
            qualifyingRemaining -= 1
        }

        return dates.enumerated().map { index, date in
            if missingDates.contains(date) {
                return DailyActivitySummary(
                    id: "DAS-\(employeeId)-\(date.isoString)",
                    employeeId: employeeId,
                    activityTypeCode: "steps",
                    activityDate: date,
                    timezone: programTimeZoneName,
                    recordedCount: nil,
                    eligibleCount: nil,
                    excludedManualCount: 0,
                    coverageStatus: .missing,
                    validationStatus: .unresolved,
                    sourceSummary: nil,
                    calculationVersion: "v1.0-demo",
                    calculatedAt: "\(date.isoString)T23:55:00-07:00",
                    lastSyncAt: nil
                )
            }
            if date == simulatedDate, let todaySteps {
                return DailyActivitySummary(
                    id: "DAS-\(employeeId)-\(date.isoString)",
                    employeeId: employeeId,
                    activityTypeCode: "steps",
                    activityDate: date,
                    timezone: programTimeZoneName,
                    recordedCount: todaySteps,
                    eligibleCount: todaySteps,
                    excludedManualCount: 0,
                    coverageStatus: .reported,
                    validationStatus: .validated,
                    sourceSummary: "Apple Health",
                    calculationVersion: "v1.0-demo",
                    calculatedAt: "\(date.isoString)T14:18:00-07:00",
                    lastSyncAt: "2027-07-15T14:18:00-07:00"
                )
            }
            let makeQualifying = qualifyingRemaining > 0
            if makeQualifying { qualifyingRemaining -= 1 }
            let steps = makeQualifying
                ? 5400 + ((index * 521) % 4400)
                : 2100 + ((index * 311) % 2500)
            return DailyActivitySummary(
                id: "DAS-\(employeeId)-\(date.isoString)",
                employeeId: employeeId,
                activityTypeCode: "steps",
                activityDate: date,
                timezone: programTimeZoneName,
                recordedCount: steps,
                eligibleCount: steps,
                excludedManualCount: 0,
                coverageStatus: .reported,
                validationStatus: .validated,
                sourceSummary: "Apple Health",
                calculationVersion: "v1.0-demo",
                calculatedAt: "\(date.isoString)T23:55:00-07:00",
                lastSyncAt: "2027-07-15T14:18:00-07:00"
            )
        }
    }

    public static func defaultNotificationPreferences() -> [NotificationPreference] {
        [
            NotificationPreference(category: .dailyGoal, label: "Daily 5,000-step goal reminders", inApp: true, email: false, mobilePush: true, mandatory: false),
            NotificationPreference(category: .missingActivity, label: "Missing activity day alerts", inApp: true, email: true, mobilePush: true, mandatory: false),
            NotificationPreference(category: .syncAlert, label: "Health synchronization alerts", inApp: true, email: true, mobilePush: true, mandatory: false),
            NotificationPreference(category: .programReminder, label: "Wellness program reminders & deadlines", inApp: true, email: true, mobilePush: true, mandatory: true),
            NotificationPreference(category: .incentiveProgress, label: "Incentive milestone updates", inApp: true, email: true, mobilePush: true, mandatory: false),
            NotificationPreference(category: .announcement, label: "Official Wellness Team announcements", inApp: true, email: true, mobilePush: false, mandatory: true),
        ]
    }
}
