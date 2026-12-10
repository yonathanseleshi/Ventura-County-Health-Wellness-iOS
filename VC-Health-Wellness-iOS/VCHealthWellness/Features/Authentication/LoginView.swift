import SwiftUI

/// Native County Employee Sign-In View.
/// - In Debug/Demonstration builds: presents clearly labeled development-only persona selection
///   and explains the planned VC Auth API + Duo MFA production flow.
/// - In Release builds: fails closed and displays an unavailable notice until production
///   authentication is implemented.
public struct LoginView: View {
    @Environment(AppContainer.self) private var container
    @Environment(AppSession.self) private var session
    @State private var selectedPersonaId: String = "persona-employee"
    @State private var showHelpSheet = false

    public init() {}

    private var isAuthenticating: Bool {
        if case .authenticating = session.lifecycleState { return true }
        return false
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: VCSpacing.space4) {
                PageHeader(
                    title: "County Employee Sign In",
                    subtitle: "Ventura County Identity & Duo MFA"
                )

                if let authError = session.lastAuthError {
                    FeedbackBanner(
                        title: "Sign-In Notice",
                        message: authError,
                        tone: .accent,
                        systemImage: "exclamationmark.triangle.fill"
                    )
                }

                ContentCard(backgroundColor: VCColors.surface, borderColor: VCColors.border) {
                    VStack(alignment: .leading, spacing: VCSpacing.space2) {
                        HStack(spacing: VCSpacing.space2) {
                            Image(systemName: "lock.shield.fill")
                                .foregroundStyle(VCColors.oceanBlue)
                                .accessibilityHidden(true)
                            Text("PRODUCTION AUTHENTICATION (PLANNED)")
                                .font(VCTypography.sectionHeadline)
                                .foregroundStyle(VCColors.headingOnLight)
                        }
                        Text("Production builds will authenticate Ventura County employees through the County VC Auth API with Duo Multifactor Authentication (MFA). Do not enter real County passwords in this demonstration scaffold.")
                            .font(VCTypography.supporting)
                            .foregroundStyle(VCColors.textSecondary)
                    }
                }

                if container.configuration.isDemoAuthenticationAllowed {
                    VStack(alignment: .leading, spacing: VCSpacing.space3) {
                        SectionHeader(title: "Development Demo Personas")

                        ForEach(session.availablePersonas) { persona in
                            personaCard(persona)
                        }

                        PrimaryButton(
                            title: "Sign In with Selected Demo Persona",
                            systemImage: "arrow.right.circle.fill",
                            isLoading: isAuthenticating,
                            accessibilityID: AccessibilityID.authDemoSignIn
                        ) {
                            Task {
                                await session.signInWithDemoPersona(personaId: selectedPersonaId)
                            }
                        }
                    }
                } else {
                    FeedbackBanner(
                        title: "Production Sign-In Unavailable",
                        message: "VC Auth API and Duo MFA integration is pending GRD Foundation Wave implementation. Demonstration sign-in is disabled in Release builds.",
                        tone: .accent,
                        systemImage: "lock.fill"
                    )
                }

                SecondaryButton(title: "Need Help Signing In?", systemImage: "questionmark.circle.fill") {
                    showHelpSheet = true
                }
            }
            .padding(VCSpacing.space4)
        }
        .background(VCColors.canvas)
        .navigationTitle("Sign In")
        .navigationBarTitleDisplayMode(.inline)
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

    private func personaCard(_ persona: DemoPersona) -> some View {
        let isSelected = selectedPersonaId == persona.id
        return Button {
            selectedPersonaId = persona.id
        } label: {
            ContentCard(
                backgroundColor: isSelected ? VCColors.oceanBlue50 : VCColors.surface,
                borderColor: isSelected ? VCColors.oceanBlue : VCColors.border
            ) {
                VStack(alignment: .leading, spacing: VCSpacing.space2) {
                    HStack {
                        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(isSelected ? VCColors.oceanBlue : VCColors.textMuted)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(persona.label)
                                .font(VCTypography.bodyEmphasis)
                                .foregroundStyle(VCColors.textDefault)
                            Text(persona.subtitle)
                                .font(VCTypography.caption)
                                .foregroundStyle(VCColors.textSecondary)
                        }
                        Spacer()
                        Badge(persona.scenarioBadge, tone: isSelected ? .primary : .neutral)
                    }
                    Text(persona.description)
                        .font(VCTypography.caption)
                        .foregroundStyle(VCColors.textMuted)
                        .multilineTextAlignment(.leading)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(persona.accessibilityID)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
