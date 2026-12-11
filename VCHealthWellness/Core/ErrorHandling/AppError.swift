import Foundation

/// Typed application error contract supporting recoverable UI states across features.
public enum AppError: LocalizedError, Equatable, Sendable {
    case authenticationUnavailableInRelease
    case sessionExpired
    case personaNotFound(String)
    case unauthorizedResource
    case networkUnavailable
    case synchronizationFailed(String)
    case healthKitUnavailable
    case healthKitRetrievalFailed(String)
    case invalidProgramConfiguration(String)
    case invalidInput(String)
    case notFound(String)

    public var errorDescription: String? {
        switch self {
        case .authenticationUnavailableInRelease:
            return "County employee authentication (VC Auth API and Duo MFA) is not yet configured for Release builds."
        case .sessionExpired:
            return "Your session has expired. Please sign in again to continue."
        case .personaNotFound(let id):
            return "Demonstration persona '\(id)' could not be loaded."
        case .unauthorizedResource:
            return "You do not have permission to view this content."
        case .networkUnavailable:
            return "Network connection is currently unavailable. Activity remains queued on your device."
        case .synchronizationFailed(let detail):
            return "Activity synchronization could not be completed: \(detail)"
        case .healthKitUnavailable:
            return "Apple Health is not available on this device."
        case .healthKitRetrievalFailed(let detail):
            return "Unable to retrieve step records from Apple Health: \(detail)"
        case .invalidProgramConfiguration(let detail):
            return "Program configuration is invalid: \(detail)"
        case .invalidInput(let detail):
            return detail
        case .notFound(let detail):
            return detail
        }
    }
}

/// Generic asynchronous loading state wrapper for feature ViewModels.
public enum LoadableState<Value: Equatable>: Equatable {
    case idle
    case loading
    case loaded(Value)
    case empty(String)
    case failed(String)
}
