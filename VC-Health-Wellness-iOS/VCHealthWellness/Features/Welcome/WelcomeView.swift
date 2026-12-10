import SwiftUI

/// Native Welcome Screen introducing Ventura County Health & Wellness
/// with access to Employee Sign-In, Health integration overview, Help & Support, and Privacy.
public struct WelcomeView: View {
    @Environment(AppContainer.self) private var container
    @State private var showLoginSheet = false
    @State private var showHelpSheet = false
    @State private var showPrivacySheet = false

    public init() {}

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: VCSpacing.space5) {
                    BrandLockup(subtitle: "County of Ventura · Employee Health & Wellness")

                    if container.configuration.environmentMode == .demonstration {
                        PrototypeBanner(simulatedDateLabel: container.clock.today.formattedLong())
                    }

                    ContentCard(
                        backgroundColor: VCColors.oceanBlue50,
                        borderColor: VCColors.oceanBlue200,
                        accentBarColor: VCColors.oceanBlue
                    ) {
                        VStack(alignment: .leading, spacing: VCSpacing.space3) {
                            Text("TRACK YOUR DAILY STEPS & COUNTY WELLNESS INCENTIVE")
                                .font(VCTypography.pageHeadline)
                                .foregroundStyle(VCColors.headingOnLight)
                            Text("An advertisement-free, County-owned wellness experience for Ventura County employees. Connect Apple Health to track daily eligible steps and follow your progress toward the 2027 Wellness Incentive.")
                                .font(VCTypography.body)
                                .foregroundStyle(VCColors.textDefault)
                            PrimaryButton(
                                title: "Employee Sign In",
                                systemImage: "person.badge.key.fill",
                                accessibilityID: AccessibilityID.welcomeSignIn
                            ) {
                                showLoginSheet = true
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: VCSpacing.space3) {
                        SectionHeader(title: "What You Can Do")
                        featureRow(
                            symbol: "figure.walk",
                            title: "Daily Step Goal & Activity Calendar",
                            detail: "View validated eligible steps, daily 5,000-step progress, and complete activity history."
                        )
                        featureRow(
                            symbol: "heart.text.square.fill",
                            title: "Read-Only Apple Health Integration",
                            detail: "Securely retrieve up to 365 days of available step counts from iPhone, Apple Watch, and compatible wearables."
                        )
                        featureRow(
                            symbol: "trophy.fill",
                            title: "2027 Wellness Incentive Progress",
                            detail: "Track qualifying days (220 required between Jan 1 and Sep 30, 2027) with transparent verification status."
                        )
                    }

                    VCDivider()

                    HStack(spacing: VCSpacing.space3) {
                        SecondaryButton(title: "Help & Support", systemImage: "questionmark.circle.fill") {
                            showHelpSheet = true
                        }
                        SecondaryButton(title: "Privacy Notice", systemImage: "hand.raised.fill") {
                            showPrivacySheet = true
                        }
                    }

                    Text("For Ventura County employees only. No commercial subscriptions, advertisements, or public self-registration.")
                        .font(VCTypography.caption)
                        .foregroundStyle(VCColors.textMuted)
                }
                .padding(VCSpacing.space4)
            }
            .background(VCColors.canvas)
            .navigationDestination(isPresented: $showLoginSheet) {
                LoginView()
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
            .sheet(isPresented: $showPrivacySheet) {
                NavigationStack {
                    PrivacyNoticeView()
                        .toolbar {
                            ToolbarItem(placement: .topBarTrailing) {
                                Button("Done") { showPrivacySheet = false }
                            }
                        }
                }
            }
        }
    }

    private func featureRow(symbol: String, title: String, detail: String) -> some View {
        ContentCard(backgroundColor: VCColors.surface, borderColor: VCColors.border) {
            HStack(alignment: .top, spacing: VCSpacing.space3) {
                Image(systemName: symbol)
                    .font(.title3)
                    .foregroundStyle(VCColors.oceanBlue)
                    .frame(width: 28)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(VCTypography.bodyEmphasis)
                        .foregroundStyle(VCColors.textDefault)
                    Text(detail)
                        .font(VCTypography.supporting)
                        .foregroundStyle(VCColors.textSecondary)
                }
            }
        }
    }
}
