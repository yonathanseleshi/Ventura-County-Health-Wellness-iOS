import Foundation

/// Environment and build-configuration boundary.
///
/// - `demonstration`: Development-only synthetic dataset and mock persona authentication (Debug builds).
/// - `productionUnavailable`: Fail-closed Release boundary until Ventura County VC Auth API,
///   Duo MFA, and production backend APIs are implemented during GRD Foundation Waves.
public enum AppEnvironmentMode: String, Sendable {
    case demonstration
    case productionUnavailable
}

public struct AppConfiguration: Sendable {
    public let environmentMode: AppEnvironmentMode
    public let appDisplayName: String
    public let bundleIdentifier: String
    public let appVersion: String
    public let programTimeZone: TimeZone
    public let countyWellnessURL: URL
    public let simulatedBaselineDate: DateOnly
    public let isDemoAuthenticationAllowed: Bool
    public let isNativeHealthKitDevModeAvailable: Bool
    public let backendBaseURL: URL?

    public init(
        environmentMode: AppEnvironmentMode,
        appDisplayName: String = "Ventura County Health & Wellness",
        bundleIdentifier: String = "gov.venturacounty.healthwellness",
        appVersion: String = "0.1.0-scaffold",
        programTimeZone: TimeZone = DateOnly.programTimeZone,
        countyWellnessURL: URL = URL(string: "https://wellness.venturacounty.gov/")!,
        simulatedBaselineDate: DateOnly = DateOnly(year: 2027, month: 7, day: 15)!,
        isDemoAuthenticationAllowed: Bool,
        isNativeHealthKitDevModeAvailable: Bool,
        backendBaseURL: URL? = nil
    ) {
        self.environmentMode = environmentMode
        self.appDisplayName = appDisplayName
        self.bundleIdentifier = bundleIdentifier
        self.appVersion = appVersion
        self.programTimeZone = programTimeZone
        self.countyWellnessURL = countyWellnessURL
        self.simulatedBaselineDate = simulatedBaselineDate
        self.isDemoAuthenticationAllowed = isDemoAuthenticationAllowed
        self.isNativeHealthKitDevModeAvailable = isNativeHealthKitDevModeAvailable
        self.backendBaseURL = backendBaseURL
    }

    public static var current: AppConfiguration {
        #if DEBUG || VC_DEMO_MODE
        return .demonstration
        #else
        return .productionUnavailable
        #endif
    }

    public static let demonstration = AppConfiguration(
        environmentMode: .demonstration,
        isDemoAuthenticationAllowed: true,
        isNativeHealthKitDevModeAvailable: true,
        backendBaseURL: nil
    )

    public static let productionUnavailable = AppConfiguration(
        environmentMode: .productionUnavailable,
        isDemoAuthenticationAllowed: false,
        isNativeHealthKitDevModeAvailable: false,
        backendBaseURL: nil
    )
}
