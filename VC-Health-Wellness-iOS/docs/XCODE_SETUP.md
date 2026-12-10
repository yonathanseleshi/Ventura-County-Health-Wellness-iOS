# macOS & Xcode Setup Guide — VCHealthWellness

## 1. Prerequisites

To compile, test, and run `VCHealthWellness` natively on macOS:
- **macOS:** Compatible with Xcode 15.4 or newer.
- **Xcode:** Xcode 15.4+ with Swift 5.9+ toolchain and iOS 17.0+ SDK installed.
- **iOS Simulator Runtime:** At least one iOS 17.0+ iPhone Simulator runtime installed via Xcode > Settings > Platforms.
- **Xcode Command Line Tools:** `xcode-select --install`
- **XcodeGen (optional, recommended for regeneration):** `brew install xcodegen`
- **Apple Developer Account (physical device only):** Authorized Ventura County Apple Developer Team for signing and HealthKit capability provisioning.

---

## 2. Repository Retrieval

Clone the repository once pushed to the approved County GitHub remote:

```bash
git clone <approved-repository-url> VC-Health-Wellness-iOS
cd VC-Health-Wellness-iOS
```

---

## 3. Canonical Project Configuration & Regeneration

Both `project.yml` (canonical XcodeGen definition) and a pre-generated `VCHealthWellness.xcodeproj` are included. Whenever files are added or reorganized, regenerate the Xcode project from `project.yml`:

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
- **Debug Configuration (`VC_DEMO_MODE`):** Enables development-only demonstration personas, synthetic July 15, 2027 dataset, and the isolated Native HealthKit Development Mode toggle in Settings.
- **Release Configuration:** Disables demonstration personas and fails closed on sign-in until production VC Auth API + Duo MFA integration is implemented.

---

## 5. Initial Simulator Execution in Xcode

1. Open `VCHealthWellness.xcodeproj`.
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

Inspect targets and schemes:

```bash
xcodebuild -list -project VCHealthWellness.xcodeproj
```

Build for generic iOS Simulator without signing:

```bash
xcodebuild \
  -project VCHealthWellness.xcodeproj \
  -scheme VCHealthWellness \
  -configuration Debug \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO \
  build
```

List available local iOS Simulator devices on your Mac:

```bash
xcrun simctl list devices available
```

Run unit tests using an available simulator name from the command above (replace `<Simulator Name>` with an actual device such as `iPhone 16`):

```bash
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

## 7. Physical iPhone Testing (HealthKit)

Simulator testing does **not** establish production HealthKit reliability. To validate `NativeHealthKitService` on a physical iPhone:

1. In Xcode, select the `VCHealthWellness` target > **Signing & Capabilities**.
2. Select the authorized Ventura County Apple Developer Team.
3. Confirm or update the provisional Bundle Identifier (`gov.venturacounty.healthwellness`).
4. Verify the **HealthKit** capability is enabled (read-only; do NOT enable Clinical Health Records).
5. Build and run on a connected physical iPhone in **Debug** configuration.
6. Sign in with a demo persona, open **More > Settings**, and enable **Isolated Native HealthKit Dev Mode**.
7. Open **Health Connections**, tap **Connect Apple Health**, and verify:
   - Only read-only **Steps** permission is requested.
   - `Sync Now` queries local Apple Health step samples without uploading to any external service.
   - Denying or toggling permission in iOS Health > Profile > Apps produces privacy-accurate observed states (`No Activity Returned` rather than claiming definitive grant/denial).
   - 365-day historical retrieval respects `America/Los_Angeles` calendar-day boundaries.

---

## 8. Known Build & Verification Limitations

- This project was generated as native Swift source in Replit (Linux container without macOS/Xcode).
- Xcode compatibility is intended and structured against iOS 17.0+ / Swift 5.9+ APIs, but **native compilation remains pending**.
- **iOS Simulator execution remains pending.**
- **Physical-device HealthKit validation remains pending.**
- No signing certificates, provisioning profiles, or Apple Developer Team IDs are included.
