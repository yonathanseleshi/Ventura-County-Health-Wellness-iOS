import SwiftUI

/// Announcements directory filtered by publication status, date window, agency, and program participation.
public struct AnnouncementsListView: View {
    public let employeeId: String

    @Environment(AppContainer.self) private var container
    @Environment(AppRouter.self) private var router

    @State private var announcements: [Announcement] = []
    @State private var isLoading = true

    public init(employeeId: String) {
        self.employeeId = employeeId
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: VCSpacing.space4) {
                PageHeader(title: "Announcements", subtitle: "Official Ventura County Wellness Team communications")

                if isLoading {
                    LoadingStateView(message: "Loading announcements...")
                } else if announcements.isEmpty {
                    EmptyStateView(
                        title: "No Active Announcements",
                        message: "There are no published announcements for your account at this time.",
                        systemImage: "megaphone.fill"
                    )
                } else {
                    ForEach(announcements) { item in
                        Button {
                            router.push(.announcementDetail(announcementId: item.id))
                        } label: {
                            ContentCard {
                                VStack(alignment: .leading, spacing: VCSpacing.space2) {
                                    HStack {
                                        Badge(item.audienceLabel, tone: .primary)
                                        Spacer()
                                        if let editionName = item.editionName {
                                            Badge(editionName, tone: .secondary)
                                        }
                                    }
                                    Text(item.title)
                                        .font(VCTypography.bodyEmphasis)
                                        .foregroundStyle(VCColors.headingOnLight)
                                        .multilineTextAlignment(.leading)
                                    Text(item.summary)
                                        .font(VCTypography.supporting)
                                        .foregroundStyle(VCColors.textSecondary)
                                        .multilineTextAlignment(.leading)
                                    Text("Published \(item.publishAt) · \(item.authorName)")
                                        .font(VCTypography.caption)
                                        .foregroundStyle(VCColors.textMuted)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(VCSpacing.space4)
        }
        .background(VCColors.canvas)
        .navigationTitle("Announcements")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            announcements = (try? await container.announcementRepository.fetchVisibleAnnouncements(employeeId: employeeId)) ?? []
            isLoading = false
        }
    }
}

/// Announcement Detail view enforcing `AnnouncementRepository.fetchAnnouncementDetail` visibility guard
/// so restricted, draft, or expired announcements cannot be exposed via direct navigation.
public struct AnnouncementDetailView: View {
    public let employeeId: String
    public let announcementId: String

    @Environment(AppContainer.self) private var container
    @State private var announcement: Announcement? = nil
    @State private var errorMessage: String? = nil
    @State private var isLoading = true

    public init(employeeId: String, announcementId: String) {
        self.employeeId = employeeId
        self.announcementId = announcementId
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: VCSpacing.space4) {
                if isLoading {
                    LoadingStateView(message: "Loading announcement...")
                } else if let errorMessage {
                    ErrorStateView(title: "Announcement Unavailable", message: errorMessage)
                } else if let announcement {
                    PageHeader(title: announcement.title, subtitle: "\(announcement.authorName) · \(announcement.audienceLabel)")
                    ContentCard {
                        VStack(alignment: .leading, spacing: VCSpacing.space3) {
                            Text(announcement.body)
                                .font(VCTypography.body)
                                .foregroundStyle(VCColors.textDefault)
                            VCDivider()
                            Text("Published: \(announcement.publishAt)")
                                .font(VCTypography.caption)
                                .foregroundStyle(VCColors.textMuted)
                            if let expires = announcement.expiresAt {
                                Text("Valid through: \(expires)")
                                    .font(VCTypography.caption)
                                    .foregroundStyle(VCColors.textMuted)
                            }
                        }
                    }
                }
            }
            .padding(VCSpacing.space4)
        }
        .background(VCColors.canvas)
        .navigationTitle("Announcement")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            do {
                announcement = try await container.announcementRepository.fetchAnnouncementDetail(
                    announcementId: announcementId,
                    employeeId: employeeId
                )
            } catch {
                errorMessage = error.localizedDescription
            }
            isLoading = false
        }
    }
}
