import SwiftUI

/// My Profile view separating read-only County-managed Employee identity from editable profile preferences.
public struct ProfileView: View {
    public let authenticatedSession: AuthenticatedSession

    @Environment(AppContainer.self) private var container
    @Environment(AppSession.self) private var session

    @State private var agencyName: String = ""
    @State private var departmentName: String = ""
    @State private var displayName: String
    @State private var bio: String
    @State private var healthConnection: HealthConnection? = nil
    @State private var personalGoal: PersonalGoal? = nil
    @State private var saveBanner: String? = nil

    public init(authenticatedSession: AuthenticatedSession) {
        self.authenticatedSession = authenticatedSession
        _displayName = State(initialValue: authenticatedSession.profile.displayName)
        _bio = State(initialValue: authenticatedSession.profile.bio ?? "")
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: VCSpacing.space4) {
                PageHeader(
                    title: "My Profile",
                    subtitle: "County employee identity and personal wellness preferences"
                )

                ContentCard(backgroundColor: VCColors.surface, borderColor: VCColors.oceanBlue200) {
                    VStack(alignment: .leading, spacing: VCSpacing.space2) {
                        Text("COUNTY-MANAGED IDENTITY (READ-ONLY)")
                            .font(VCTypography.sectionHeadline)
                            .foregroundStyle(VCColors.headingOnLight)
                        profileRow("First Name", authenticatedSession.employee.firstName)
                        profileRow("Last Name", authenticatedSession.employee.lastName)
                        profileRow("County Username", authenticatedSession.employee.username)
                        profileRow("Employee ID", authenticatedSession.employee.employeeNumber)
                        profileRow("Email", authenticatedSession.employee.email)
                        profileRow("Agency", agencyName)
                        profileRow("Department", departmentName)
                        profileRow("Directory Source", authenticatedSession.employee.directorySource)
                    }
                }
                .accessibilityIdentifier(AccessibilityID.profileDetails)

                ContentCard {
                    VStack(alignment: .leading, spacing: VCSpacing.space3) {
                        Text("PROFILE PREFERENCES")
                            .font(VCTypography.sectionHeadline)
                            .foregroundStyle(VCColors.headingOnLight)
                        LabeledTextField(label: "Display Name", placeholder: "Preferred display name", text: $displayName)
                        LabeledTextField(label: "Wellness Bio", placeholder: "Optional bio", text: $bio)

                        if let saveBanner {
                            FeedbackBanner(title: "Profile Updated", message: saveBanner, tone: .secondary, systemImage: "checkmark.circle.fill")
                        }

                        PrimaryButton(title: "Save Profile Preferences", systemImage: "checkmark.circle.fill") {
                            Task {
                                if let updated = try? await container.profileRepository.updateProfile(
                                    userId: authenticatedSession.account.id,
                                    displayName: displayName.isEmpty ? authenticatedSession.employee.fullName : displayName,
                                    bio: bio.isEmpty ? nil : bio,
                                    preferredPronouns: nil
                                ) {
                                    session.updateProfile(updated)
                                    saveBanner = "Display preferences saved for this session."
                                }
                            }
                        }
                    }
                }

                ContentCard {
                    VStack(alignment: .leading, spacing: VCSpacing.space2) {
                        Text("WELLNESS SUMMARY")
                            .font(VCTypography.sectionHeadline)
                            .foregroundStyle(VCColors.headingOnLight)
                        profileRow("Active Program", "2027 Wellness Incentive (Enrolled)")
                        profileRow("Personal Goal", personalGoal.map { "\($0.targetCount.formatted()) steps / \($0.periodType.rawValue)" } ?? "Not configured")
                        profileRow("Health Connection", healthConnection?.syncStatus.displayLabel ?? "Not connected")
                    }
                }
            }
            .padding(VCSpacing.space4)
        }
        .background(VCColors.canvas)
        .navigationTitle("My Profile")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            if let org = try? await container.employeeRepository.fetchOrganizationAffiliation(employeeId: authenticatedSession.employee.id) {
                agencyName = org.agency.name
                departmentName = org.department.name
            }
            healthConnection = try? await container.healthConnectionRepository.fetchHealthConnection(employeeId: authenticatedSession.employee.id)
            personalGoal = try? await container.personalGoalRepository.fetchActiveGoal(userId: authenticatedSession.account.id)
        }
    }

    private func profileRow(_ label: String, _ value: String) -> some View {
        HStack(alignment: .top) {
            Text(label)
                .font(VCTypography.caption)
                .foregroundStyle(VCColors.textSecondary)
            Spacer()
            Text(value)
                .font(VCTypography.caption.weight(.semibold))
                .foregroundStyle(VCColors.textDefault)
                .multilineTextAlignment(.trailing)
        }
    }
}
