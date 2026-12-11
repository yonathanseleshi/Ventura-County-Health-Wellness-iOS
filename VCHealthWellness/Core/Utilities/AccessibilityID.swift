import Foundation

/// Stable, Appium-ready accessibility identifiers aligned with the Ventura County
/// Health & Wellness Angular Web application and Quality Engineering guidelines.
public enum AccessibilityID {
    // Authentication & Welcome
    public static let welcomeSignIn = "welcome.sign-in"
    public static let authDemoSignIn = "auth.demo-sign-in"
    public static let authPersonaEmployee = "auth.persona.employee"
    public static let authPersonaNewEmployee = "auth.persona.new-employee"
    public static let authPersonaWellnessAdmin = "auth.persona.wellness-admin"
    public static let authPersonaSystemAdmin = "auth.persona.system-admin"
    public static let authPersonaDelayedSync = "auth.persona.delayed-sync"

    // Onboarding
    public static let onboardingContinue = "onboarding.continue"
    public static let onboardingBack = "onboarding.back"
    public static let onboardingSkipHealth = "onboarding.skip-health"
    public static let onboardingComplete = "onboarding.complete"

    // Bottom Navigation Tabs
    public static let navHome = "navigation.home"
    public static let navActivity = "navigation.activity"
    public static let navPrograms = "navigation.programs"
    public static let navRewards = "navigation.rewards"
    public static let navMore = "navigation.more"

    // Dashboard
    public static let dashboardStepCount = "dashboard.step-count"
    public static let dashboardIncentiveProgress = "dashboard.incentive-progress"
    public static let dashboardNotificationsButton = "dashboard.notifications"
    public static let dashboardViewActivity = "dashboard.view-activity"
    public static let dashboardViewRewards = "dashboard.view-rewards"
    public static let dashboardHealthSummary = "dashboard.health-summary"

    // Activity
    public static let activityCalendar = "activity.calendar"
    public static let activityDateSelection = "activity.date-selection"
    public static let activityPersonalGoalCard = "activity.personal-goal"
    public static let activityEditGoalButton = "activity.edit-goal"

    // Programs & Rewards
    public static let programsList = "programs.list"
    public static let rewardsQualifyingDays = "rewards.qualifying-days"

    // Health Connections & Sync
    public static let healthConnect = "health.connect"
    public static let healthSyncNow = "health.sync-now"
    public static let healthSyncHistory = "health.sync-history"
    public static let healthHistoricalSync = "health.historical-sync"
    public static let healthActivitySources = "health.activity-sources"
    public static let healthTroubleshooting = "health.troubleshooting"

    // Profile, Notifications, Settings
    public static let profileDetails = "profile.details"
    public static let notificationsMarkAllRead = "notifications.mark-all-read"
    public static let settingsSignOut = "settings.sign-out"
    public static let settingsResetDemoData = "settings.reset-demo-data"
    public static let settingsRestartOnboarding = "settings.restart-onboarding"
}
