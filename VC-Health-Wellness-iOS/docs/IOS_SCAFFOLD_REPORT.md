# Ventura County Health & Wellness Native iOS Scaffold Report

**Project:** `VCHealthWellness` (`VC-Health-Wellness-iOS`)  
**Version:** `0.1.0-scaffold`  
**Minimum Deployment Target (Provisional):** iOS 17.0 (pending County employee device-population review)  
**Simulated Baseline Date:** July 15, 2027 (`America/Los_Angeles`)  
**Reference Angular Web Commit:** `f6fd0aeccfb09a758e820b5975444ab16d9f8f36`

---

## 1. Cross-Platform Alignment Summary

The native SwiftUI scaffold was aligned directly with the refined Angular Web repository (`VC-Health-Wellness-Web`) and the supplied platform specifications:
- **Domain Rules (`ActivityIncentiveRules.swift`):** Mirrors eligibility, distinct qualifying-date deduplication, missing vs. confirmed zero distinction, manual-entry exclusion, unknown provenance classification, safe incentive evaluation, personal goal independence, and announcement visibility guards. Note: deduplication intentionally resolves conflicts by authoritative validation status and latest `calculatedAt` revision rather than blindly preferring a higher step count.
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
| County Logo | Text-based `BrandLockup` with Ocean Blue & Sun Yellow accent bar | Obtain original County of Ventura logo assets from the County Executive Office and confirm compact mobile branding rules |
| App Icon | Temporary placeholder `AppIcon` asset catalog entry (Ocean Blue/Forest Green/Sun Yellow geometric badge) | Replace with County-approved iOS AppIcon asset |
| Privacy Notice | Clearly labeled `PROTOTYPE-DRAFT-2027.1` placeholder | Replace with County-approved legal privacy notice and consent workflow |
| Support Contacts | Clearly labeled placeholder guidance in `HelpSupportView` | Configure official County Wellness Team support channels |
| Appearance | Light appearance enforced (`UIUserInterfaceStyle = Light`) | Establish approved dark-mode extension in Design System before enabling |

---

## 3. Explicitly Deferred Production Implementation

Per Section 41 of the specification, the following remain deferred to GRD Foundation Waves and Feature Packets:
- Production VC Auth API and Duo MFA integration (`Release` builds fail closed).
- Production County employee directory & roster synchronization.
- Production backend REST/GraphQL APIs and database persistence.
- Production health-data upload, multi-source overlap reconciliation, and final wearable source eligibility policies.
- Production HealthKit background delivery (`HKObserverQuery` / `enableBackgroundDelivery`) validation on physical devices.
- Official incentive verification workflows and external financial distribution.
- Production APNs push notification infrastructure.
- Production Apple Developer signing, provisioning profiles, and County MDM / App Store distribution.
