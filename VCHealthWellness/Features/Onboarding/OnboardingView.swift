import SwiftUI

/// Resumable 9-step native iOS Employee Onboarding flow:
/// 1. Welcome
/// 2. Employee identity confirmation
/// 3. Profile initialization
/// 4. Privacy & activity-data explanation
/// 5. Apple Health integration introduction
/// 6. HealthKit connection setup (deferrable; never auto-prompts on launch)
/// 7. Historical activity synchronization explanation
/// 8. Wellness program introduction
/// 9. Completion
public struct OnboardingView: View {
    public let authenticatedSession: AuthenticatedSession

    @Environment(AppContainer.self) private var container
    @Environment(AppSession.self) private var session

    @State private var currentStep: Int
    @State private var completedSteps: Set<Int>
    @State private var displayName: String
    @State private var bio: String
    @State private var privacyAcknowledged: Bool = false
    @State private var healthSetupAttempted: Bool = false
    @State private var deferredHealthSetup: Bool = false
    @State private var statusMessage: String? = nil
    @State private var showHelpSheet = false

    public init(authenticatedSession: AuthenticatedSession) {
        self.authenticatedSession = authenticatedSession
        _currentStep = State(initialValue: max(1, min(OnboardingProgress.totalSteps, authenticatedSession.onboarding.currentStep)))
        _completedSteps = State(initialValue: Set(authenticatedSession.onboarding.completedSteps))
        _displayName = State(initialValue: authenticatedSession.profile.displayName)
        _bio = State(initialValue: authenticatedSession.profile.bio ?? "")
        _deferredHealthSetup = State(initialValue: authenticatedSession.onboarding.deferredHealthSetup)
    }

    public var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                progressHeader

                ScrollView {
                    VStack(alignment: .leading, spacing: VCSpacing.space4) {
                        stepContent
                        if let statusMessage {
                            FeedbackBanner(title: "Status", message: statusMessage, tone: .secondary, systemImage: "checkmark.circle.fill")
                        }
                    }
                    .padding(VCSpacing.space4)
                }
                .background(VCColors.canvas)

                footerControls
            }
            .navigationTitle("Employee Setup")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Help") { showHelpSheet = true }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Sign Out") {
                        Task { await session.signOut() }
                    }
                }
            }
            .sheet(isPresented: $showHelpSheet) {
                NavigationStack {
                    HelpSupportView()
                        .toolbar {
                            ToolbarItem(placement: .topBarTrailing) {
                                Button("Done") { showHelpSheet = false }
                            }
                        }
                }
            }
        }
    }

    private var progressHeader: some View {
        VStack(alignment: .leading, spacing: VCSpacing.space2) {
            HStack {
                Text("Step \(currentStep) of \(OnboardingProgress.totalSteps)")
                    .font(VCTypography.caption.weight(.bold))
                    .foregroundStyle(VCColors.oceanBlue)
                Spacer()
                Text("\(Int((Double(currentStep) / Double(OnboardingProgress.totalSteps)) * 100))%")
                    .font(VCTypography.caption.monospacedDigit())
                    .foregroundStyle(VCColors.textMuted)
            }
            ProgressView(value: Double(currentStep), total: Double(OnboardingProgress.totalSteps))
                .tint(VCColors.oceanBlue)
        }
        .padding(.horizontal, VCSpacing.space4)
        .padding(.vertical, VCSpacing.space3)
        .background(VCColors.surface)
        .overlay(alignment: .bottom) { VCDivider() }
    }

    @ViewBuilder
    private var stepContent: some View {
        switch currentStep {
        case 1:
            PageHeader(title: "Welcome, \(authenticatedSession.employee.firstName)", subtitle: "Let's set up your Ventura County Health & Wellness app.")
            ContentCard {
                VStack(alignment: .leading, spacing: VCSpacing.space2) {
                    Text("This quick setup confirms your County employee identity, explains how read-only Apple Health step tracking works, and introduces the 2027 Wellness Incentive.")
                        .font(VCTypography.body)
                        .foregroundStyle(VCColors.textDefault)
                    Text("Your progress is saved automatically so you can resume at any time.")
                        .font(VCTypography.supporting)
                        .foregroundStyle(VCColors.textSecondary)
                }
            }

        case 2:
            PageHeader(title: "Confirm Employee Identity", subtitle: "County-managed directory record (read-only)")
            ContentCard {
                VStack(alignment: .leading, spacing: VCSpacing.space2) {
                    identityRow("Name", authenticatedSession.employee.fullName)
                    identityRow("Employee ID", authenticatedSession.employee.employeeNumber)
                    identityRow("County Username", authenticatedSession.employee.username)
                    identityRow("Email", authenticatedSession.employee.email)
                    identityRow("Directory Source", authenticatedSession.employee.directorySource)
                }
            }
            Text("If any County-managed identity field appears incorrect, contact Wellness Support after completing setup.")
                .font(VCTypography.caption)
                .foregroundStyle(VCColors.textMuted)

        case 3:
            PageHeader(title: "Initialize Your Profile", subtitle: "Customize your personal wellness display preferences")
            ContentCard {
                VStack(alignment: .leading, spacing: VCSpacing.space3) {
                    LabeledTextField(label: "Display Name", placeholder: "Your display name", text: $displayName)
                    LabeledTextField(label: "Short Bio (Optional)", placeholder: "Favorite walking trail or wellness goal", text: $bio)
                }
            }

        case 4:
            PageHeader(title: "Privacy & Activity Data", subtitle: "Draft prototype summary — not an approved legal notice")
            ContentCard(backgroundColor: VCColors.oceanBlue50, borderColor: VCColors.oceanBlue200) {
                VStack(alignment: .leading, spacing: VCSpacing.space2) {
                    Text("• Only step-count data is requested from Apple Health (read-only).")
                    Text("• Unrelated medical records, heart rate, sleep, or nutrition data are never requested.")
                    Text("• Manually entered steps are excluded from official incentive qualification.")
                    Text("• Supervisors and agency managers do not automatically receive personal health records.")
                }
                .font(VCTypography.supporting)
                .foregroundStyle(VCColors.textDefault)
            }
            ContentCard {
                ToggleRow(
                    title: "I have reviewed this prototype privacy overview",
                    subtitle: "Version PROTOTYPE-DRAFT-2027.1",
                    isOn: $privacyAcknowledged
                )
            }

        case 5:
            PageHeader(title: "Apple Health Integration", subtitle: "How your iPhone and wearable steps flow securely")
            HealthSetupGuidanceCard(
                title: "Step Data Flow",
                steps: [
                    "Your iPhone, Apple Watch, or compatible wearable companion app records steps into Apple Health.",
                    "Ventura County Health & Wellness requests read-only access to Steps only.",
                    "You can review or revoke access at any time in the iOS Health app under Profile > Apps.",
                    "Because Apple protects read-permission privacy, this app observes whether step records are returned rather than claiming definitive grant status."
                ]
            )

        case 6:
            PageHeader(title: "Connect Apple Health", subtitle: "Optional now — you can also connect later in Health Connections")
            ContentCard(backgroundColor: VCColors.surface, borderColor: VCColors.oceanBlue200) {
                VStack(alignment: .leading, spacing: VCSpacing.space3) {
                    Text("Tap below to initiate the read-only Apple Health step authorization flow. In demonstration mode, this simulates the native connection without reading personal data.")
                        .font(VCTypography.supporting)
                        .foregroundStyle(VCColors.textSecondary)

                    PrimaryButton(
                        title: healthSetupAttempted ? "Apple Health Authorization Requested" : "Connect Apple Health",
                        systemImage: "heart.text.square.fill",
                        accessibilityID: AccessibilityID.healthConnect
                    ) {
                        Task {
                            do {
                                _ = try await container.syncCoordinator.connectAppleHealth(employeeId: authenticatedSession.employee.id)
                                healthSetupAttempted = true
                                deferredHealthSetup = false
                                statusMessage = container.syncCoordinator.lastSyncFeedback
                            } catch {
                                statusMessage = "Unable to complete Apple Health authorization: \(error.localizedDescription)"
                            }
                        }
                    }

                    SecondaryButton(
                        title: "Skip Health Setup for Now",
                        accessibilityID: AccessibilityID.onboardingSkipHealth
                    ) {
                        deferredHealthSetup = true
                        statusMessage = "Health setup deferred. You can connect Apple Health anytime from Home or More > Health Connections."
                        advanceStep()
                    }
                }
            }

        case 7:
            PageHeader(title: "Historical Activity Sync", subtitle: "Up to 365 days of available Apple Health history")
            ContentCard {
                VStack(alignment: .leading, spacing: VCSpacing.space2) {
                    Text("Unlike legacy step-tracking tools that lost missed days, Ventura County Health & Wellness supports retrieving up to 365 days of available, authorized step history.")
                        .font(VCTypography.body)
                    Text("Actual historical coverage depends on records stored on your iPhone and your Apple Health permissions. Background sync is best-effort; you can run manual or historical recovery anytime.")
                        .font(VCTypography.supporting)
                        .foregroundStyle(VCColors.textSecondary)
                }
            }

        case 8:
            PageHeader(title: "2027 Wellness Incentive", subtitle: "January 1 – September 30, 2027 (273 inclusive days)")
            ContentCard(backgroundColor: VCColors.forestGreen50, borderColor: VCColors.forestGreen200) {
                VStack(alignment: .leading, spacing: VCSpacing.space2) {
                    Text("• Daily Requirement: 5,000+ validated eligible steps")
                    Text("• Annual Requirement: 220 distinct qualifying days")
                    Text("• Eligible Population: All Ventura County employees")
                    Text("• Official verification is completed by the County Wellness Team; financial incentive distribution is handled outside this app.")
                }
                .font(VCTypography.supporting)
                .foregroundStyle(VCColors.textDefault)
            }

        default:
            PageHeader(title: "You're Ready to Begin", subtitle: "Setup complete for \(authenticatedSession.employee.fullName)")
            ContentCard(backgroundColor: VCColors.oceanBlue50, borderColor: VCColors.oceanBlue200) {
                VStack(alignment: .leading, spacing: VCSpacing.space2) {
                    Text("Your employee profile is configured and ready. Tap Finish Setup to open your Employee Dashboard.")
                        .font(VCTypography.body)
                    if deferredHealthSetup {
                        Text("Reminder: You deferred Apple Health setup. Visit Health Connections whenever you are ready to link your device.")
                            .font(VCTypography.caption)
                            .foregroundStyle(VCColors.textSecondary)
                    }
                }
            }
        }
    }

    private var footerControls: some View {
        HStack(spacing: VCSpacing.space3) {
            if currentStep > 1 {
                SecondaryButton(title: "Back", accessibilityID: AccessibilityID.onboardingBack) {
                    currentStep = max(1, currentStep - 1)
                    statusMessage = nil
                    persistProgress(completed: false)
                }
            }

            if currentStep < OnboardingProgress.totalSteps {
                PrimaryButton(
                    title: "Continue",
                    isDisabled: currentStep == 4 && !privacyAcknowledged,
                    accessibilityID: AccessibilityID.onboardingContinue
                ) {
                    if currentStep == 3 {
                        Task {
                            if let updated = try? await container.profileRepository.updateProfile(
                                userId: authenticatedSession.account.id,
                                displayName: displayName.isEmpty ? authenticatedSession.employee.fullName : displayName,
                                bio: bio.isEmpty ? nil : bio,
                                preferredPronouns: nil
                            ) {
                                session.updateProfile(updated)
                            }
                        }
                    }
                    advanceStep()
                }
            } else {
                PrimaryButton(
                    title: "Finish Setup",
                    systemImage: "checkmark.circle.fill",
                    accessibilityID: AccessibilityID.onboardingComplete
                ) {
                    completedSteps.insert(OnboardingProgress.totalSteps)
                    persistProgress(completed: true)
                }
            }
        }
        .padding(VCSpacing.space4)
        .background(VCColors.surface)
        .overlay(alignment: .top) { VCDivider() }
    }

    private func advanceStep() {
        completedSteps.insert(currentStep)
        currentStep = min(OnboardingProgress.totalSteps, currentStep + 1)
        statusMessage = nil
        persistProgress(completed: false)
    }

    private func persistProgress(completed: Bool) {
        let updated = OnboardingProgress(
            userId: authenticatedSession.account.id,
            flowVersion: authenticatedSession.onboarding.flowVersion,
            currentStep: currentStep,
            completedSteps: Array(completedSteps).sorted(),
            completedAt: completed ? container.clock.nowIso : nil,
            deferredHealthSetup: deferredHealthSetup
        )
        Task {
            await session.updateOnboarding(updated)
        }
    }

    private func identityRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
                .font(VCTypography.caption)
                .foregroundStyle(VCColors.textSecondary)
            Spacer()
            Text(value)
                .font(VCTypography.caption.weight(.semibold))
                .foregroundStyle(VCColors.textDefault)
        }
    }
}
