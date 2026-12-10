# Ventura County Health & Wellness — Native iOS Application

**Repository:** `VC-Health-Wellness-iOS`  
**Project:** `VCHealthWellness` (`gov.venturacounty.healthwellness`, provisional)  
**Platform:** Native iOS 17.0+ (Swift 5.9+, SwiftUI, Swift Charts, HealthKit, Security, XCTest)  
**Status:** Initial Native SwiftUI Scaffold (Demonstration Prototype — NOT production ready)  
**Cross-Platform Reference:** [VC-Health-Wellness-Web](https://github.com/yonathanseleshi/VC-Health-Wellness-Web) (`f6fd0aeccfb09a758e820b5975444ab16d9f8f36`)

---

## Overview

This repository contains the genuine native SwiftUI iOS application scaffold for the **Ventura County Employee Health & Wellness Platform**. It delivers the employee-facing mobile wellness experience and establishes the native Apple HealthKit (read-only step count) integration and synchronization architecture.

### Key Architectural Highlights
- **100% Native Apple Stack:** Swift, SwiftUI, Observation (`@Observable`), Swift Concurrency (`async`/`await`), `NavigationStack`, `TabView`, Swift Charts, Apple HealthKit, Security (Keychain abstraction), and XCTest/XCUITest. Zero third-party runtime dependencies.
- **Stakeholder-Approved Bottom Tab Navigation:** Five primary tabs (`Home`, `Activity`, `Programs`, `Rewards`, `More`) with independent `NavigationStack`s, programmatic notification deep-linking, and tab reselection pop-to-root.
- **County of Ventura Brand Convergence:** Ocean Blue (`#0033A1`), Forest Green (`#007934`), Sun Yellow (`#F7BE00`), White, Black, and approved light tint ramps (`50`, `100`, `200`) only. Derived darker shades (`300`, `700`, `900`) are excluded.
- **Deterministic Cross-Platform Fixtures:** Fixed simulated baseline of **July 15, 2027** (`America/Los_Angeles`). Primary employee **Maria Rivera** (`EMP-001` / `DEMO-001042`) has **6,420** eligible steps today (128.4% of 5,000) and **156 of 220** qualifying days (64 remaining, 70.91%) in the 2027 Wellness Incentive (Jan 1 – Sep 30, 2027).
- **Read-Only HealthKit & Sync Architecture:** Separates `MockHealthKitService` (default stakeholder demo) from isolated `NativeHealthKitService` (`HKHealthStore`, `HKQuantityType(.stepCount)`, `HKSampleQuery`, `HKAnchoredObjectQuery`, `HKMetadataKeyWasUserEntered` provenance). Respects HealthKit's read-authorization privacy model.
- **Fail-Closed Release Configuration:** `Debug` enables development-only demo personas (`VC_DEMO_MODE`); `Release` disables mock sign-in and fails closed until County VC Auth API + Duo MFA are integrated.

---

## Quick Start on macOS

See [`docs/XCODE_SETUP.md`](docs/XCODE_SETUP.md) for complete build, simulator, and physical-device instructions.

```bash
# Optional: regenerate VCHealthWellness.xcodeproj from canonical project.yml
brew install xcodegen
xcodegen generate

# Open in Xcode
open VCHealthWellness.xcodeproj
```

---

## Documentation

- [`docs/XCODE_SETUP.md`](docs/XCODE_SETUP.md) — macOS prerequisites, XcodeGen regeneration, Simulator execution, `xcodebuild` commands, and physical iPhone HealthKit testing.
- [`docs/TESTING.md`](docs/TESTING.md) — Unit tests, UI tests, Appium-ready accessibility identifiers, and physical-device validation checklist.
- [`docs/IOS_SCAFFOLD_REPORT.md`](docs/IOS_SCAFFOLD_REPORT.md) — Architecture inventory, cross-platform alignment notes, known limitations, and GRD Foundation Wave roadmap.

---

## Validation Status Notice

This native SwiftUI project was authored in a Linux environment without macOS or Xcode:
- **Native Xcode compilation:** Pending verification on macOS.
- **iOS Simulator execution:** Pending verification on macOS.
- **Physical iPhone HealthKit testing:** Pending verification with an authorized County Apple Developer Team.
