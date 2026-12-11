import SwiftUI

/// Account, notification preferences, privacy, isolated native HealthKit dev toggle,
/// demonstration reset, and sign-out settings.
public struct SettingsView: View {
    public let authenticatedSession: AuthenticatedSession

    @Environment(AppContainer.self) private var container
    @Environment(AppSession.self) private var session
    @Environment(AppRouter.self) private var router

    @State private var notificationPrefs: [NotificationPreference] = []
    @State private var userPrefs: UserPreferences? = nil
    @State private var showResetConfirm = false
    @State private var showSignOutConfirm = false
    @State private var statusBanner: String? = nil

    public init(authenticatedSession: AuthenticatedSession) {
        self.authenticatedSession = authenticatedSession
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: VCSpacing.space4) {
                PageHeader(title: "Settings", subtitle: "Preferences, notifications, privacy, and application details")

                if let statusBanner {
                    FeedbackBanner(title: "Updated", message: statusBanner, tone: .secondary, systemImage: "checkmark.circle.fill")
                }

                ContentCard {
                    VStack(alignment: .leading, spacing: VCSpacing.space3) {
                        Text("NOTIFICATION PREFERENCES")
                            .font(VCTypography.sectionHeadline)
                            .foregroundStyle(VCColors.headingOnLight)
                        Text("Push notifications are synthetic in this prototype; APNs delivery is deferred to production.")
                            .font(VCTypography.caption)
                            .foregroundStyle(VCColors.textMuted)

                        ForEach($notificationPrefs) { $pref in
                            VCDivider()
                            ToggleRow(
                                title: pref.label,
                                subtitle: pref.mandatory ? "Mandatory County wellness notice" : "In-app & mobile reminders",
                                isOn: Binding(
                                    get: { pref.inApp },
                                    set: { newValue in
                                        pref.inApp = newValue
                                        Task {
                                            _ = try? await container.notificationRepository.updateNotificationPreference(
                                                userId: authenticatedSession.account.id,
                                                preference: pref
                                            )
                                        }
                                    }
                                ),
                                isDisabled: pref.mandatory
                            )
                        }
                    }
                }

                ContentCard {
                    VStack(alignment: .leading, spacing: VCSpacing.space2) {
                        Text("QUICK LINKS")
                            .font(VCTypography.sectionHeadline)
                            .foregroundStyle(VCColors.headingOnLight)
                        SecondaryButton(title: "Health Connections", systemImage: "heart.text.square.fill") {
                            router.push(.healthConnections)
                        }
                        SecondaryButton(title: "Personal Step Goals", systemImage: "flag.fill") {
                            router.push(.personalGoals)
                        }
                        SecondaryButton(title: "Prototype Privacy Information", systemImage: "hand.raised.fill") {
                            router.push(.privacyNotice)
                        }
                        SecondaryButton(title: "Help & Support", systemImage: "questionmark.circle.fill") {
                            router.push(.helpSupport)
                        }
                    }
                }

                if container.configuration.environmentMode == .demonstration {
                    ContentCard(backgroundColor: VCColors.sunYellow50, borderColor: VCColors.sunYellow200) {
                        VStack(alignment: .leading, spacing: VCSpacing.space3) {
                            Text("DEVELOPMENT & DEMONSTRATION CONTROLS")
                                .font(VCTypography.sectionHeadline)
                                .foregroundStyle(VCColors.textDefault)

                            if container.configuration.isNativeHealthKitDevModeAvailable {
                                ToggleRow(
                                    title: "Native HealthKit Diagnostic Mode",
                                    subtitle: "Isolated local-only HKHealthStore inspection using device clock (no synthetic employee mutation or external upload).",
                                    isOn: Binding(
                                        get: { container.isNativeHealthKitDevMode },
                                        set: { container.setNativeHealthKitDevMode($0) }
                                    )
                                )
                            }

                            SecondaryButton(
                                title: "Simulate First-Time Onboarding",
                                systemImage: "arrow.counterclockwise",
                                accessibilityID: AccessibilityID.settingsRestartOnboarding
                            ) {
                                Task {
                                    await session.restartOnboarding()
                                }
                            }

                            SecondaryButton(
                                title: "Reset Demonstration Data",
                                systemImage: "trash.fill",
                                accessibilityID: AccessibilityID.settingsResetDemoData
                            ) {
                                showResetConfirm = true
                            }
                        }
                    }
                }

                ContentCard {
                    VStack(alignment: .leading, spacing: VCSpacing.space1) {
                        Text("APPLICATION INFORMATION")
                            .font(VCTypography.sectionHeadline)
                            .foregroundStyle(VCColors.headingOnLight)
                        Text("Application: \(container.configuration.appDisplayName)")
                        Text("Version: \(container.configuration.appVersion)")
                        Text("Bundle ID: \(container.configuration.bundleIdentifier) (Provisional)")
                        Text("Environment: \(container.configuration.environmentMode.rawValue)")
                    }
                    .font(VCTypography.caption)
                    .foregroundStyle(VCColors.textSecondary)
                }

                SecondaryButton(
                    title: "Sign Out",
                    systemImage: "rectangle.portrait.and.arrow.right",
                    accessibilityID: AccessibilityID.settingsSignOut
                ) {
                    showSignOutConfirm = true
                }
            }
            .padding(VCSpacing.space4)
        }
        .background(VCColors.canvas)
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Reset all synthetic demonstration data to initial July 15, 2027 baseline?", isPresented: $showResetConfirm, titleVisibility: .visible) {
            Button("Reset Demo Data", role: .destructive) {
                Task {
                    await session.resetDemoAndReload()
                    statusBanner = "Demonstration dataset restored to baseline."
                }
            }
            Button("Cancel", role: .cancel) {}
        }
        .confirmationDialog("Sign out of Ventura County Health & Wellness?", isPresented: $showSignOutConfirm, titleVisibility: .visible) {
            Button("Sign Out", role: .destructive) {
                Task {
                    router.resetAllPaths()
                    await session.signOut()
                }
            }
            Button("Cancel", role: .cancel) {}
        }
        .task {
            notificationPrefs = (try? await container.notificationRepository.fetchNotificationPreferences(userId: authenticatedSession.account.id)) ?? []
            userPrefs = try? await container.preferencesRepository.fetchPreferences(userId: authenticatedSession.account.id)
        }
    }
}
