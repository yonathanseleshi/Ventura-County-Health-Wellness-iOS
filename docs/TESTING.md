# Testing & Quality Engineering Guide — VCHealthWellness

## 1. Test Targets

| Target | Framework | Scope |
|---|---|---|
| `VCHealthWellnessTests` | XCTest | Pure domain rules, Maria Rivera fixture invariants, null/negative activity states, conflicting revisions, distinct qualifying dates, manual-entry exclusion, unknown provenance, invalid program configuration, personal goal independence, authentication/onboarding lifecycle, Release fail-closed behavior, session/persona state isolation, scoped checkpoints, stable batch keys & simulated idempotent retries, historical date validation & cancellation, native diagnostic repository/clock/availability isolation, announcement visibility guards, and notification read states. |
| `VCHealthWellnessUITests` | XCUITest | Representative UI journeys for Demo Sign-In, First-Time Onboarding, 5-tab Bottom Navigation, Dashboard, Activity Calendar, Rewards, Health Connections, Profile, and Sign Out. |

---

## 2. HealthKit Testability & Injection

All HealthKit-dependent workflows inject `HealthKitServiceProtocol` and `ApplicationClock`. Unit tests run exclusively against `MockHealthKitService`, `StubHealthKitService`, `MockHealthActivityUploadRepository`, and `LocalDiagnosticHealthStore` without requiring real Apple Health hardware.

Physical-device HealthKit validation (real `HKHealthStore`, `HKSampleQuery`, `HKAnchoredObjectQuery`, `HKMetadataKeyWasUserEntered`, task cancellation via `HKHealthStore.stop(_:)`, and `HKObserverQuery` background delivery) must be executed on a signed development iPhone per `docs/XCODE_SETUP.md`.

---

## 3. Appium-Ready Accessibility Identifiers

All stable identifiers are centralized in `VCHealthWellness/Core/Utilities/AccessibilityID.swift` and aligned with the Angular Web application:

- `welcome.sign-in`, `auth.demo-sign-in`, `auth.persona.employee`, `auth.persona.new-employee`, `auth.persona.wellness-admin`, `auth.persona.system-admin`, `auth.persona.delayed-sync`
- `onboarding.continue`, `onboarding.back`, `onboarding.skip-health`, `onboarding.complete`
- `navigation.home`, `navigation.activity`, `navigation.programs`, `navigation.rewards`, `navigation.more`
- `dashboard.step-count`, `dashboard.incentive-progress`, `dashboard.notifications`, `dashboard.view-activity`, `dashboard.view-rewards`, `dashboard.health-summary`
- `activity.calendar`, `activity.date-selection`, `activity.personal-goal`, `activity.edit-goal`
- `programs.list`, `rewards.qualifying-days`
- `health.connect`, `health.sync-now`, `health.sync-history`, `health.historical-sync`, `health.activity-sources`, `health.troubleshooting`
- `profile.details`, `notifications.mark-all-read`, `settings.sign-out`, `settings.reset-demo-data`, `settings.restart-onboarding`

---

## 4. Verification Status

- Unit and UI test source files are complete and registered in `project.yml` and `VCHealthWellness.xcodeproj`.
- **Execution status:** Not executed in Replit (no macOS/Xcode Simulator). Run `Cmd + U` in Xcode or `xcodebuild test` on macOS.
