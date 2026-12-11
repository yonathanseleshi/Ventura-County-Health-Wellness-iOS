import XCTest
@testable import VCHealthWellness

@MainActor
final class AuthenticationAndOnboardingTests: XCTestCase {
    func testEstablishedEmployeeSignInReachesAuthenticatedState() async {
        let container = AppContainer(configuration: .demonstration)
        let session = AppSession(container: container)

        await session.initialize()
        XCTAssertEqual(session.lifecycleState, .unauthenticated)

        await session.signInWithDemoPersona(personaId: "persona-employee")
        guard case .authenticated(let active) = session.lifecycleState else {
            return XCTFail("Expected established employee persona to reach authenticated state.")
        }
        XCTAssertEqual(active.employee.id, "EMP-001")
        XCTAssertTrue(active.onboarding.isCompleted)
        XCTAssertEqual(session.unreadNotificationCount, 3)
    }

    func testFirstTimeEmployeeRequiresOnboardingAndCanCompleteResumably() async {
        let container = AppContainer(configuration: .demonstration)
        let session = AppSession(container: container)

        await session.initialize()
        await session.signInWithDemoPersona(personaId: "persona-new-employee")

        guard case .onboardingRequired(let active) = session.lifecycleState else {
            return XCTFail("Expected first-time persona to require onboarding.")
        }
        XCTAssertEqual(active.employee.id, "EMP-004")
        XCTAssertEqual(active.onboarding.currentStep, 1)

        var midProgress = active.onboarding
        midProgress.currentStep = 6
        midProgress.completedSteps = [1, 2, 3, 4, 5]
        midProgress.deferredHealthSetup = true
        await session.updateOnboarding(midProgress)

        guard case .onboardingRequired(let resumed) = session.lifecycleState else {
            return XCTFail("Expected onboarding to remain active while incomplete.")
        }
        XCTAssertEqual(resumed.onboarding.currentStep, 6)
        XCTAssertTrue(resumed.onboarding.deferredHealthSetup)

        var completed = resumed.onboarding
        completed.currentStep = 9
        completed.completedSteps = Array(1...9)
        completed.completedAt = container.clock.nowIso
        await session.updateOnboarding(completed)

        guard case .authenticated = session.lifecycleState else {
            return XCTFail("Expected transition to authenticated once onboarding completes.")
        }
    }

    func testReleaseConfigurationFailsClosedForDemoAuthenticationAndDiagnosticMode() async {
        let container = AppContainer(configuration: .productionUnavailable)
        let session = AppSession(container: container)

        await session.initialize()
        XCTAssertTrue(session.availablePersonas.isEmpty)

        await session.signInWithDemoPersona(personaId: "persona-employee")
        XCTAssertEqual(session.lifecycleState, .unauthenticated)
        XCTAssertNotNil(session.lastAuthError)

        // Native diagnostic mode must remain unavailable in Release configuration
        container.setNativeHealthKitDevMode(true)
        XCTAssertFalse(container.isNativeHealthKitDevMode)
    }

    func testPersonaSwitchAndSignOutClearTransientFeedbackAndIsolateCheckpoints() async {
        let container = AppContainer(configuration: .demonstration)
        let session = AppSession(container: container)
        await session.initialize()

        await session.signInWithDemoPersona(personaId: "persona-employee")
        _ = await container.syncCoordinator.performSyncNow(employeeId: "EMP-001", mode: .manual)
        XCTAssertNotNil(container.syncCoordinator.lastSyncFeedback)
        let emp1Scope = container.syncCoordinator.scope(for: "EMP-001")
        XCTAssertNotNil(container.syncCoordinator.checkpoint(for: emp1Scope))

        // Switch persona -> transient feedback cleared, EMP-009 has no checkpoint
        await session.signInWithDemoPersona(personaId: "persona-delayed-sync")
        XCTAssertNil(container.syncCoordinator.lastSyncFeedback)
        let emp9Scope = container.syncCoordinator.scope(for: "EMP-009")
        XCTAssertNil(container.syncCoordinator.checkpoint(for: emp9Scope))

        // Sign out clears transient state
        _ = await container.syncCoordinator.performSyncNow(employeeId: "EMP-009", mode: .manual)
        XCTAssertNotNil(container.syncCoordinator.lastSyncFeedback)
        await session.signOut()
        XCTAssertNil(container.syncCoordinator.lastSyncFeedback)
        XCTAssertEqual(session.lifecycleState, .unauthenticated)
    }

    func testSessionResetClearsDemoCheckpointsAndRestoresBaseline() async {
        let container = AppContainer(configuration: .demonstration)
        let session = AppSession(container: container)
        await session.initialize()
        await session.signInWithDemoPersona(personaId: "persona-employee")

        _ = await container.syncCoordinator.performSyncNow(employeeId: "EMP-001", mode: .manual)
        let scope = container.syncCoordinator.scope(for: "EMP-001")
        XCTAssertNotNil(container.syncCoordinator.checkpoint(for: scope))

        await session.resetDemoAndReload()
        XCTAssertNil(container.syncCoordinator.checkpoint(for: scope))
    }
}
