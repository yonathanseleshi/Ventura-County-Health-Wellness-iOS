import XCTest

/// Representative XCUITest journeys for macOS Xcode Simulator validation.
/// Uses stable Appium-ready accessibility identifiers defined in `AccessibilityID`.
/// NOTE: UI tests have NOT been executed inside Replit; run on macOS with Xcode Simulator.
final class VCHealthWellnessUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testDemoSignInDashboardTabsAndSignOutJourney() throws {
        let app = XCUIApplication()
        app.launch()

        // 1. Welcome -> Sign In
        let welcomeSignIn = app.buttons["welcome.sign-in"]
        XCTAssertTrue(welcomeSignIn.waitForExistence(timeout: 5))
        welcomeSignIn.tap()

        // 2. Select Maria Rivera persona & sign in
        let mariaPersona = app.buttons["auth.persona.employee"]
        XCTAssertTrue(mariaPersona.waitForExistence(timeout: 5))
        mariaPersona.tap()

        let demoSignIn = app.buttons["auth.demo-sign-in"]
        XCTAssertTrue(demoSignIn.exists)
        demoSignIn.tap()

        // 3. Verify Dashboard elements
        XCTAssertTrue(app.otherElements["dashboard.step-count"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.otherElements["dashboard.incentive-progress"].exists)

        // 4. Navigate Bottom Tabs: Activity, Programs, Rewards, More
        app.tabBars.buttons["Activity"].tap()
        XCTAssertTrue(app.otherElements["activity.calendar"].waitForExistence(timeout: 5))

        app.tabBars.buttons["Programs"].tap()
        XCTAssertTrue(app.navigationBars["Programs"].waitForExistence(timeout: 5))

        app.tabBars.buttons["Rewards"].tap()
        XCTAssertTrue(app.otherElements["rewards.qualifying-days"].waitForExistence(timeout: 5))

        app.tabBars.buttons["More"].tap()
        XCTAssertTrue(app.navigationBars["More"].waitForExistence(timeout: 5))

        // 5. Open Health Connections
        app.buttons["Health Connections"].tap()
        XCTAssertTrue(app.buttons["health.sync-now"].waitForExistence(timeout: 5))
        app.navigationBars.buttons.element(boundBy: 0).tap()

        // 6. Open Profile
        app.buttons["My Profile"].tap()
        XCTAssertTrue(app.otherElements["profile.details"].waitForExistence(timeout: 5))
        app.navigationBars.buttons.element(boundBy: 0).tap()

        // 7. Sign Out
        app.buttons["settings.sign-out"].tap()
        app.sheets.buttons["Sign Out"].tap()
        XCTAssertTrue(welcomeSignIn.waitForExistence(timeout: 5))
    }

    func testFirstTimeEmployeeOnboardingJourney() throws {
        let app = XCUIApplication()
        app.launch()

        app.buttons["welcome.sign-in"].tap()
        app.buttons["auth.persona.new-employee"].tap()
        app.buttons["auth.demo-sign-in"].tap()

        // Verify onboarding starts
        let continueBtn = app.buttons["onboarding.continue"]
        XCTAssertTrue(continueBtn.waitForExistence(timeout: 5))
    }
}
