# macOS & Xcode Setup Guide — VCHealthWellness

## 1. Prerequisites

To compile, test, and run `VCHealthWellness` natively on macOS:
- **macOS:** Compatible with Xcode 15.4 or newer.
- **Xcode:** Xcode 15.4+ (shipping Swift 5.9+ compiler and iOS 17.0+ SDK).
- **Swift Language Mode vs. Compiler Version:** The project configures `SWIFT_VERSION = 5.0` (Swift 5 language mode) for maximum compatibility while requiring a **Swift 5.9+ compiler** (Xcode 15.4+) for `@Observable` and iOS 17 SwiftUI / Swift Charts APIs.
- **Provisional Minimum Deployment Target:** iOS 17.0 (`IPHONEOS_DEPLOYMENT_TARGET = 17.0`), pending County employee device-population review.
- **iOS Simulator Runtime:** At least one iOS 17.0+ iPhone Simulator runtime installed via Xcode > Settings > Platforms.
- **Xcode Command Line Tools:** `xcode-select --install`
- **XcodeGen (optional, recommended for regeneration):** `brew install xcodegen`
- **Apple Developer Account (physical device only):** Authorized Ventura County Apple Developer Team for signing and HealthKit capability provisioning.

---

## 2. Repository Retrieval

```bash
git clone https://github.com/yonathanseleshi/Ventura-County-Health-Wellness-iOS.git
cd Ventura-County-Health-Wellness-iOS
```

The native Xcode project (`VCHealthWellness.xcodeproj`) and canonical XcodeGen definition (`project.yml`) live directly at the repository root.

---

## 3. Canonical Project Configuration & Regeneration

`project.yml` is the canonical XcodeGen configuration. A pre-generated `VCHealthWellness.xcodeproj` with the shared `VCHealthWellness` scheme is also committed and kept in sync with `project.yml`.

Whenever Swift source files, resources, or targets are added or reorganized, regenerate the Xcode project from the repository root:

```bash
brew install xcodegen
xcodegen generate
```

Open the project in Xcode:

```bash
open VCHealthWellness.xcodeproj
```

---

## 4. Schemes & Build Configurations

- **Shared Scheme:** `VCHealthWellness`
  - **Targets:** `VCHealthWellness` (App), `VCHealthWellnessTests` (Unit Tests), `VCHealthWellnessUITests` (UI Tests).
- **Debug Configuration (`VC_DEMO_MODE`):** Enables development-only demonstration personas, synthetic July 15, 2027 dataset, and the isolated **Native HealthKit Diagnostic Mode** toggle in Settings.
- **Release Configuration:** Disables demonstration personas and Native HealthKit Diagnostic Mode and fails closed on sign-in until production VC Auth API + Duo MFA integration is implemented.

---

## 5. Initial Simulator Execution in Xcode

1. Open `VCHealthWellness.xcodeproj` from the repository root.
2. Select the `VCHealthWellness` scheme.
3. Choose an installed iPhone Simulator (e.g., iPhone 15 / iPhone 16 running iOS 17.0+).
4. Press `Cmd + B` to build, then `Cmd + R` to launch.
5. Tap **Employee Sign In**, select **Maria Rivera**, and verify:
   - Dashboard shows `6,420` steps (128.4% of 5,000) and `156 / 220` qualifying days (70.91%).
   - Bottom tabs navigate across Home, Activity, Programs, Rewards, and More.
   - Activity Calendar distinguishes July 11 (Missing), July 3 (Confirmed Zero), July 12 (Pending Validation), and June 5 (Excluded Manual Activity).
6. Press `Cmd + U` to execute unit and UI tests.

---

## 6. Command-Line Build & Test (`xcodebuild`)

Run from the repository root (`Ventura-County-Health-Wellness-iOS/`):

```bash
# Inspect targets and schemes
xcodebuild -list -project VCHealthWellness.xcodeproj

# Build for generic iOS Simulator without signing
xcodebuild \
  -project VCHealthWellness.xcodeproj \
  -scheme VCHealthWellness \
  -configuration Debug \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO \
  build

# List available local iOS Simulator devices
xcrun simctl list devices available

# Run unit tests (replace <Simulator Name> with an available device such as iPhone 16)
xcodebuild \
  -project VCHealthWellness.xcodeproj \
  -scheme VCHealthWellness \
  -configuration Debug \
  -destination 'platform=iOS Simulator,name=<Simulator Name>' \
  -only-testing:VCHealthWellnessTests \
  CODE_SIGNING_ALLOWED=NO \
  test
```

---

## 7. Physical iPhone Testing (Native HealthKit Diagnostic Mode)

Simulator testing does **not** establish production HealthKit reliability. To validate `NativeHealthKitService` on a physical iPhone:

1. In Xcode, select the `VCHealthWellness` target > **Signing & Capabilities**.
2. Select the authorized Ventura County Apple Developer Team.
3. Confirm or update the provisional Bundle Identifier (`gov.venturacounty.healthwellness`).
4. Verify the **HealthKit** capability is enabled (read-only; do NOT enable Clinical Health Records).
5. Build and run on a connected physical iPhone in **Debug** configuration.
6. Sign in with a demo persona, open **More > Settings**, and enable **Native HealthKit Diagnostic Mode**.
7. Open **Health Connections**, tap **Connect Apple Health**, and verify:
   - Only read-only **Steps** permission is requested.
   - Diagnostic subject is isolated to `DIAG-LOCAL-DEVICE` using the real device clock; Maria Rivera's synthetic activity and demo sync history remain untouched.
   - `Sync Now` inspects local Apple Health step samples without fabricating backend upload/validation timestamps or transmitting data externally.
   - Denying or toggling permission in iOS Health > Profile > Apps produces privacy-accurate observed states (`No Activity Returned` rather than claiming definitive grant/denial).
   - 365-day historical inspection respects `America/Los_Angeles` calendar-day boundaries and supports mid-operation cancellation.

---

## 8. App Icon & Build Validation Limitations

- **App Icon Placeholder:** `VCHealthWellness/Resources/Assets.xcassets/AppIcon.appiconset` includes a clearly identified temporary placeholder icon (`AppIcon-Placeholder-1024.png`). It is **not** an officially approved County of Ventura icon and must be replaced before distribution.
- **Native Verification Pending:** This project was authored and statically checked in a Linux container without macOS or Xcode. Native compilation, iOS Simulator execution, and physical-device HealthKit testing remain pending on macOS.
- **No Signing Assets:** No signing certificates, provisioning profiles, or Apple Developer Team IDs are included.
