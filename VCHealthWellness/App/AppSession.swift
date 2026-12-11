import Foundation
import Observation

/// Root application lifecycle state machine.
public enum AppLifecycleState: Equatable {
    case initializing
    case unauthenticated
    case authenticating
    case onboardingRequired(AuthenticatedSession)
    case authenticated(AuthenticatedSession)
    case sessionExpired
    case error(String)
}

@MainActor
@Observable
public final class AppSession {
    public private(set) var lifecycleState: AppLifecycleState = .initializing
    public private(set) var availablePersonas: [DemoPersona] = []
    public private(set) var unreadNotificationCount: Int = 0
    public private(set) var lastAuthError: String? = nil

    private let container: AppContainer

    public init(container: AppContainer) {
        self.container = container
    }

    public var currentSession: AuthenticatedSession? {
        switch lifecycleState {
        case .authenticated(let session), .onboardingRequired(let session):
            return session
        default:
            return nil
        }
    }

    public func initialize() async {
        lifecycleState = .initializing
        availablePersonas = await container.authRepository.availableDemoPersonas()
        if let restored = await container.authRepository.restoreSession() {
            await applyAuthenticatedSession(restored)
        } else {
            lifecycleState = .unauthenticated
        }
    }

    public func signInWithDemoPersona(personaId: String) async {
        guard container.configuration.isDemoAuthenticationAllowed else {
            lastAuthError = AppError.authenticationUnavailableInRelease.localizedDescription
            lifecycleState = .unauthenticated
            return
        }
        container.cancelAndClearSyncStateForSessionChange(clearScopedState: false)
        lifecycleState = .authenticating
        lastAuthError = nil
        do {
            let session = try await container.authRepository.signInWithDemoPersona(personaId: personaId)
            await applyAuthenticatedSession(session)
        } catch {
            lastAuthError = error.localizedDescription
            lifecycleState = .unauthenticated
        }
    }

    public func updateOnboarding(_ progress: OnboardingProgress) async {
        guard let session = currentSession else { return }
        do {
            let saved = try await container.authRepository.updateOnboardingProgress(progress)
            let updated = AuthenticatedSession(
                account: session.account,
                employee: session.employee,
                profile: session.profile,
                roles: session.roles,
                onboarding: saved
            )
            lifecycleState = saved.isCompleted ? .authenticated(updated) : .onboardingRequired(updated)
        } catch {
            lifecycleState = .error(error.localizedDescription)
        }
    }

    public func restartOnboarding() async {
        guard let session = currentSession else { return }
        let reset = OnboardingProgress(
            userId: session.account.id,
            flowVersion: session.onboarding.flowVersion,
            currentStep: 1,
            completedSteps: [],
            completedAt: nil,
            deferredHealthSetup: false
        )
        await updateOnboarding(reset)
    }

    public func updateProfile(_ profile: UserProfile) {
        guard let session = currentSession else { return }
        let updated = AuthenticatedSession(
            account: session.account,
            employee: session.employee,
            profile: profile,
            roles: session.roles,
            onboarding: session.onboarding
        )
        lifecycleState = updated.onboarding.isCompleted ? .authenticated(updated) : .onboardingRequired(updated)
    }

    public func refreshUnreadNotifications() async {
        guard let userId = currentSession?.account.id else {
            unreadNotificationCount = 0
            return
        }
        unreadNotificationCount = (try? await container.notificationRepository.unreadCount(userId: userId)) ?? 0
    }

    public func simulateSessionExpiration() async {
        container.cancelAndClearSyncStateForSessionChange(clearScopedState: false)
        await container.authRepository.signOut()
        unreadNotificationCount = 0
        lifecycleState = .sessionExpired
    }

    public func signOut() async {
        container.cancelAndClearSyncStateForSessionChange(clearScopedState: false)
        await container.authRepository.signOut()
        unreadNotificationCount = 0
        lastAuthError = nil
        lifecycleState = .unauthenticated
    }

    public func resetDemoAndReload() async {
        let currentPersona = await container.store.currentPersonaId
        await container.resetDemonstrationData()
        if let currentPersona {
            await signInWithDemoPersona(personaId: currentPersona)
        } else {
            await initialize()
        }
    }

    private func applyAuthenticatedSession(_ session: AuthenticatedSession) async {
        if session.onboarding.isCompleted {
            lifecycleState = .authenticated(session)
        } else {
            lifecycleState = .onboardingRequired(session)
        }
        await refreshUnreadNotifications()
    }
}
