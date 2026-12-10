import SwiftUI

/// Root view coordinating Welcome/Authentication, Resumable Onboarding,
/// Session Expiration, and the Authenticated Bottom TabView Shell.
public struct AppRootView: View {
    @Environment(AppContainer.self) private var container
    @Environment(AppSession.self) private var session
    @Environment(AppRouter.self) private var router

    public init() {}

    public var body: some View {
        Group {
            switch session.lifecycleState {
            case .initializing:
                VStack(spacing: VCSpacing.space5) {
                    BrandLockup()
                    LoadingStateView(message: "Preparing Ventura County Health & Wellness...")
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(VCColors.canvas)

            case .unauthenticated, .authenticating:
                WelcomeView()

            case .sessionExpired:
                NavigationStack {
                    VStack(spacing: VCSpacing.space5) {
                        BrandLockup()
                        FeedbackBanner(
                            title: "Session Expired",
                            message: "Your County wellness session has expired. Sign in again to continue.",
                            tone: .accent,
                            systemImage: "lock.fill"
                        )
                        PrimaryButton(title: "Return to Sign In", systemImage: "person.badge.key.fill") {
                            Task { await session.signOut() }
                        }
                    }
                    .padding(VCSpacing.space4)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(VCColors.canvas)
                }

            case .onboardingRequired(let activeSession):
                OnboardingView(authenticatedSession: activeSession)

            case .authenticated(let activeSession):
                EmployeeTabView(authenticatedSession: activeSession)

            case .error(let message):
                VStack(spacing: VCSpacing.space4) {
                    BrandLockup()
                    ErrorStateView(message: message) {
                        Task { await session.initialize() }
                    }
                }
                .padding(VCSpacing.space4)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(VCColors.canvas)
            }
        }
        .preferredColorScheme(.light)
        .task {
            if case .initializing = session.lifecycleState {
                await session.initialize()
            }
        }
    }
}
