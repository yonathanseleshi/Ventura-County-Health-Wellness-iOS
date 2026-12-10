import Foundation

public enum HealthPlatformProvider: String, Codable, Equatable, Sendable {
    case appleHealthKit = "apple_healthkit"
    case androidHealthConnect = "android_health_connect"
    case none

    public var displayName: String {
        switch self {
        case .appleHealthKit: return "Apple Health"
        case .androidHealthConnect: return "Android Health Connect"
        case .none: return "Not Connected"
        }
    }
}

/// Observable Apple HealthKit state reflecting Apple's read-authorization privacy model.
/// Completion of an authorization request is NEVER treated as definitive proof of read access.
public enum ObservedHealthAccessState: String, Codable, Equatable, Sendable {
    case healthKitUnavailable = "healthkit_unavailable"
    case setupRequired = "setup_required"
    case authorizationRequestCompleted = "authorization_request_completed"
    case activityReceived = "activity_received"
    case noActivityReturned = "no_activity_returned"
    case retrievalFailed = "retrieval_failed"
    case statusUnknown = "status_unknown"

    public var displayLabel: String {
        switch self {
        case .healthKitUnavailable: return "Apple Health Unavailable"
        case .setupRequired: return "Setup Required"
        case .authorizationRequestCompleted: return "Authorization Requested"
        case .activityReceived: return "Activity Received"
        case .noActivityReturned: return "No Activity Returned"
        case .retrievalFailed: return "Retrieval Failed"
        case .statusUnknown: return "Status Unknown"
        }
    }
}

public enum HealthSyncStatus: String, Codable, Equatable, Sendable {
    case setupRequired = "setup_required"
    case activityReceived = "activity_received"
    case syncPending = "sync_pending"
    case recentlySynced = "recently_synced"
    case syncDelayed = "sync_delayed"
    case syncFailed = "sync_failed"
    case historicalAccessLimited = "historical_access_limited"
    case statusUnavailable = "status_unavailable"

    public var displayLabel: String {
        switch self {
        case .setupRequired: return "Setup Required"
        case .activityReceived: return "Activity Received"
        case .syncPending: return "Sync Pending"
        case .recentlySynced: return "Recently Synced"
        case .syncDelayed: return "Sync Delayed"
        case .syncFailed: return "Sync Failed"
        case .historicalAccessLimited: return "Historical Access Limited"
        case .statusUnavailable: return "Status Unavailable"
        }
    }
}

/// DM014 AppInstallation — Pseudonymous app installation descriptor.
public struct AppInstallation: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let userId: String
    public let installationKey: String
    public let platform: String
    public let appVersion: String
    public let osVersion: String
    public var lastSeenAt: String
}

/// DM015 HealthConnection — Employee-to-Apple-Health association with distinct operational timestamps.
public struct HealthConnection: Identifiable, Codable, Equatable, Sendable {
    public enum AssociationStatus: String, Codable, Equatable, Sendable {
        case connected
        case disconnected
        case setupRequired = "setup_required"
    }

    public let id: String
    public let employeeId: String
    public let provider: HealthPlatformProvider
    public let mobileAppVersion: String?
    public let osVersion: String?
    public var associationStatus: AssociationStatus
    public var observedAccessState: ObservedHealthAccessState
    public var syncStatus: HealthSyncStatus
    public var linkedAt: String?
    /// Last time step records were retrieved from Apple Health on-device.
    public var lastNativeRetrievalAt: String?
    /// Last time an activity batch was acknowledged by the backend.
    public var lastBackendUploadAt: String?
    /// Last time backend validation completed for this connection.
    public var lastBackendValidationAt: String?
    /// Last time the application refreshed server state.
    public var lastAppRefreshAt: String?
    public var pendingLocalBatchCount: Int
    public var pendingBackendValidationDays: Int
}

/// DM016 HealthCapabilitySnapshot — Observed platform capabilities with privacy-accurate evidence note.
public struct HealthCapabilitySnapshot: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let connectionId: String
    public let observedAt: String
    public let availability: String
    public let stepAccess: String
    public let historyAccess: String
    public let backgroundAccess: String
    public let evidenceNote: String
}

/// DM017 ActivitySource — Observed source reporting into Apple Health.
public struct ActivitySource: Identifiable, Codable, Equatable, Sendable {
    public enum SourceType: String, Codable, Equatable, Sendable {
        case phone
        case watch
        case wearableCompanion = "wearable_companion"
    }

    public enum EligibilityDisposition: String, Codable, Equatable, Sendable {
        case accepted
        case reviewRequired = "review_required"
        case excludedManual = "excluded_manual"
    }

    public let id: String
    public let connectionId: String
    public let provider: HealthPlatformProvider
    public let originatingAppId: String
    public let displayName: String
    public let sourceType: SourceType
    public let eligibilityDisposition: EligibilityDisposition
    public let lastSeenAt: String
}

/// DM018 ConnectionSource
public struct ConnectionSource: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let connectionId: String
    public let sourceId: String
    public let firstSeenAt: String
    public let lastSeenAt: String
}

/// DM019 SyncRun — Traceable synchronization execution record.
public struct SyncRun: Identifiable, Codable, Equatable, Sendable {
    public enum Mode: String, Codable, Equatable, Sendable {
        case initialBackfill = "initial_backfill"
        case incremental
        case foreground
        case background
        case manual
        case recovery

        public var displayLabel: String {
            switch self {
            case .initialBackfill: return "Initial 365-Day Backfill"
            case .incremental: return "Incremental Sync"
            case .foreground: return "Foreground Sync"
            case .background: return "Background Delivery"
            case .manual: return "Manual Sync"
            case .recovery: return "Historical Recovery"
            }
        }
    }

    public enum Status: String, Codable, Equatable, Sendable {
        case succeeded
        case partial
        case failed
        case inProgress = "in_progress"
    }

    public let id: String
    public let connectionId: String
    public let employeeId: String
    public let mode: Mode
    public let requestedStart: DateOnly
    public let requestedEnd: DateOnly
    public let status: Status
    public let startedAt: String
    public let completedAt: String?
    public let retrievedCount: Int
    public let acceptedCount: Int
    public let rejectedManualCount: Int
    public let errorCode: String?
    public let isSyntheticDemoRun: Bool
}

/// DM020 SyncBatch — Idempotent upload batch boundary.
public struct SyncBatch: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let syncRunId: String
    public let clientBatchKey: String
    public let sequence: Int
    public let recordCount: Int
    public let processingStatus: String
    public let receivedAt: String
}

/// DM021 SyncCoverage — Evidence of queried and processed historical range.
public struct SyncCoverage: Equatable, Codable, Sendable {
    public let connectionId: String
    public let requestedRangeStart: DateOnly
    public let requestedRangeEnd: DateOnly
    public var coveredDays: Int
    public var missingDaysCount: Int
    public var missingDates: [DateOnly]
    public var lastRecoveryAt: String?
    public var historicalDaysAvailable: Int
}

/// DM022 SyncIssue — Sanitized operational diagnostics (no raw health samples).
public struct SyncIssue: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let connectionId: String
    public let employeeId: String
    public let syncRunId: String?
    public let category: String
    public let severity: String
    public let status: String
    public let occurredAt: String
    public let resolvedAt: String?
    public let sanitizedDetails: String
    public let recommendedAction: String
}

/// DM023 LocalSyncCheckpoint — Opaque device-local HealthKit query anchor representation.
public struct LocalSyncCheckpoint: Codable, Equatable, Sendable {
    public let localConnectionKey: String
    public let queryFingerprint: String
    public let opaqueAnchorData: Data?
    public let baselineDate: DateOnly
    public let updatedAt: Date
}

/// DM024 LocalPendingActivityBatch — Account-isolated pending upload queue entry.
public struct LocalPendingActivityBatch: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let localEmployeeKey: String
    public let batchKey: String
    public let recordCount: Int
    public let rangeStart: DateOnly
    public let rangeEnd: DateOnly
    public var retryCount: Int
    public var nextRetryAt: Date?
    public var state: String
}
