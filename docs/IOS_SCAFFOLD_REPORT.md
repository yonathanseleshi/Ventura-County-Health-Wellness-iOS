# Ventura County Health & Wellness Native iOS Scaffold Report

**Project:** `VCHealthWellness` (`Ventura-County-Health-Wellness-iOS`)  
**Version:** `0.1.0-scaffold`  
**Swift Language Mode:** Swift 5 (`SWIFT_VERSION = 5.0`), requiring Swift 5.9+ compiler (Xcode 15.4+)  
**Minimum Deployment Target (Provisional):** iOS 17.0 (pending County employee device-population review)  
**Simulated Baseline Date:** July 15, 2027 (`America/Los_Angeles`)  
**Reference Angular Web Commit:** `f6fd0aeccfb09a758e820b5975444ab16d9f8f36`

---

## 1. Cross-Platform Alignment Summary

The native SwiftUI scaffold is aligned with the refined Angular Web repository (`VC-Health-Wellness-Web`) and the supplied platform specifications:
- **Domain Rules (`ActivityIncentiveRules.swift`):** Mirrors eligibility, distinct qualifying-date deduplication, missing vs. confirmed zero distinction, null/negative activity rejection into `.unresolved`, newer-revision precedence (preventing older validated records from superseding newer rejections), manual-entry exclusion, unknown provenance classification, safe incentive evaluation, personal goal independence, and announcement visibility guards.
- **Synthetic Fixtures (`SyntheticDatasetFixture.swift`):** Preserves Maria Rivera (`EMP-001`, `DEMO-001042`, `USR-001`) at `6,420` steps on July 15, 2027 (`128.4%` of `5,000`) and `156 / 220` qualifying days (`64` remaining, `70.91%`), along with all documented special dates (`2027-07-11` missing, `2027-07-03` confirmed zero, `2027-07-12` pending validation, `2027-06-05` 1,500 excluded manual steps) and 5 representative personas.
- **Stakeholder Decisions Applied:**
  - Native SwiftUI Bottom Tab Navigation (`Home`, `Activity`, `Programs`, `Rewards`, `More`) supersedes earlier Drawer Navigation guidance.
  - Light County surfaces (`White`, `Canvas`, tint levels `50`, `100`, `200` only) supersede darker derived shades (`300`, `700`, `900` excluded).
  - Sun Yellow is never used for icons or paired with white text.
  - Optional engagement modules (`activity_insights`, `achievements`, `challenges`, `leaderboards`, `groups`, `community`, `employee_messaging`) remain disabled by default.

---

## 2. Prototype Substitutions & Brand Governance

| Area | Prototype State | Production Requirement |
|---|---|---|
| Typography | Native iOS Dynamic Type system fonts (`.condensed` bold headlines, regular subheadlines, medium body, `.monospacedDigit()` metrics) | Confirm native iOS embedding licenses for Futura PT Condensed Bold, Oswald Regular, and Futura PT Medium in `DesignTokens.swift` |
| Secondary Text Colors | `[PROPOSED]` neutral slate metadata extensions (`textSecondary`, `textMuted`) alongside County Black (`#000000`) primary body copy | Confirm whether secondary metadata should remain neutral slate or converge to pure County Black during visual Design System review |
| County Logo | Text-based `BrandLockup` with Ocean Blue & Sun Yellow accent bar | Obtain original County of Ventura logo assets from the County Executive Office and confirm compact mobile branding rules |
| App Icon | Temporary placeholder `AppIcon-Placeholder-1024.png` (clearly non-official geometric prototype badge) | Replace with County-approved iOS AppIcon asset before distribution |
| Privacy Notice | Clearly labeled `PROTOTYPE-DRAFT-2027.1` placeholder | Replace with County-approved legal privacy notice and consent workflow |
| Support Contacts | Clearly labeled placeholder guidance in `HelpSupportView` | Configure official County Wellness Team support channels |
| Appearance | Light appearance enforced (`UIUserInterfaceStyle = Light`) | Establish approved dark-mode extension in Design System before enabling |

---

## 3. Future Device-Change & Multi-Installation Requirements

While production persistence is deferred, the synchronization architecture introduces `HealthSyncScope` (`installationId`, `subjectId`, `connectionId`, `platform`, `queryFingerprint`, `syncMode`) rather than assuming a single global checkpoint. Future Foundation Waves will address:
- **Application Reinstall:** Generates a new installation key, invalidating stale local anchors and triggering a bounded 365-day historical recovery.
- **Device Replacement:** Establishes a new device connection record and runs historical recovery once Apple Health iCloud/encrypted backup restores local samples.
- **Multiple Installations:** Backend deduplicates uploaded samples by `healthKitSampleUUID` and `employeeId` across installations.
- **HealthKit Access Changes:** Observable access state transitions without assuming permanent read grants; re-authorization triggers bounded historical recovery.
- **Protected Persistence:** Replace in-memory prototype pending batches with encrypted device-local storage (never `UserDefaults` or unprotected files).

---

## 4. Explicitly Deferred Production Implementation

The following remain deferred to GRD Foundation Waves and Feature Packets:
- Production VC Auth API and Duo MFA integration (`Release` builds fail closed).
- Production County employee directory & roster synchronization.
- Production backend REST/GraphQL APIs and database persistence.
- Production health-data upload, multi-source overlap reconciliation, and final wearable source eligibility policies.
- Production HealthKit background delivery (`HKObserverQuery` / `enableBackgroundDelivery`) validation on physical devices.
- Official incentive verification workflows and external financial distribution.
- Production APNs push notification infrastructure.
- Production Apple Developer signing, provisioning profiles, and County MDM / App Store distribution.
