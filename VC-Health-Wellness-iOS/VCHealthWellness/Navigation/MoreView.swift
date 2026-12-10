import SwiftUI

/// More tab providing structured access to Health Connections, Announcements, Notifications,
/// Wellness Resources, My Profile, Settings, Help & Support, and Sign Out.
public struct MoreView: View {
    public let authenticatedSession: AuthenticatedSession

    @Environment(AppSession.self) private var session
    @Environment(AppRouter.self) private var router
    @State private var showSignOutConfirm = false

    public init(authenticatedSession: AuthenticatedSession) {
        self.authenticatedSession = authenticatedSession
    }

    public var body: some View {
        List {
            Section {
                HStack(spacing: VCSpacing.space3) {
                    Image(systemName: "person.crop.circle.fill")
                        .font(.largeTitle)
                        .foregroundStyle(VCColors.oceanBlue)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(authenticatedSession.profile.displayName)
                            .font(VCTypography.bodyEmphasis)
                            .foregroundStyle(VCColors.textDefault)
                        Text("\(authenticatedSession.employee.employeeNumber) · \(authenticatedSession.employee.username)")
                            .font(VCTypography.caption)
                            .foregroundStyle(VCColors.textMuted)
                    }
                }
                .padding(.vertical, VCSpacing.space1)
            }

            Section("Health & Connectivity") {
                moreRow("Health Connections", symbol: "heart.text.square.fill", route: .healthConnections)
            }

            Section("Communications & Resources") {
                NavigationLink(value: FeatureRoute.notifications) {
                    HStack {
                        Label("Notifications", systemImage: "bell.fill")
                        Spacer()
                        if session.unreadNotificationCount > 0 {
                            Badge("\(session.unreadNotificationCount) unread", tone: .primary)
                        }
                    }
                }
                moreRow("Announcements", symbol: "megaphone.fill", route: .announcements)
                moreRow("Wellness Resources", symbol: "book.fill", route: .wellnessResources)
            }

            Section("Account & Support") {
                moreRow("My Profile", symbol: "person.fill", route: .profile)
                moreRow("Settings", symbol: "gearshape.fill", route: .settings)
                moreRow("Help & Support", symbol: "questionmark.circle.fill", route: .helpSupport)
            }

            Section {
                Button(role: .destructive) {
                    showSignOutConfirm = true
                } label: {
                    Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
                }
                .accessibilityIdentifier(AccessibilityID.settingsSignOut)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(VCColors.canvas)
        .navigationTitle("More")
        .confirmationDialog("Sign out of Ventura County Health & Wellness?", isPresented: $showSignOutConfirm, titleVisibility: .visible) {
            Button("Sign Out", role: .destructive) {
                Task {
                    router.resetAllPaths()
                    await session.signOut()
                }
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    private func moreRow(_ title: String, symbol: String, route: FeatureRoute) -> some View {
        NavigationLink(value: route) {
            Label(title, systemImage: symbol)
                .foregroundStyle(VCColors.textDefault)
        }
    }
}
