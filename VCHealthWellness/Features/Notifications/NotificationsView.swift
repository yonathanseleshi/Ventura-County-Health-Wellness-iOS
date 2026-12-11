import SwiftUI

/// In-app Notifications inbox with consistent unread badge updates, mark-as-read,
/// mark-all-as-read, and destination deep-linking.
public struct NotificationsView: View {
    public let userId: String

    @Environment(AppContainer.self) private var container
    @Environment(AppSession.self) private var session
    @Environment(AppRouter.self) private var router

    @State private var items: [NotificationItem] = []
    @State private var isLoading = true

    public init(userId: String) {
        self.userId = userId
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: VCSpacing.space4) {
                PageHeader(
                    title: "Notifications",
                    subtitle: session.unreadNotificationCount > 0
                        ? "\(session.unreadNotificationCount) unread notification(s)"
                        : "All notifications read"
                )

                if items.contains(where: { !$0.isRead }) {
                    SecondaryButton(
                        title: "Mark All as Read",
                        systemImage: "checkmark.circle.fill",
                        accessibilityID: AccessibilityID.notificationsMarkAllRead
                    ) {
                        Task {
                            try? await container.notificationRepository.markAllAsRead(userId: userId)
                            await loadNotifications()
                        }
                    }
                }

                if isLoading {
                    LoadingStateView(message: "Loading notifications...")
                } else if items.isEmpty {
                    EmptyStateView(
                        title: "No Notifications",
                        message: "You have no wellness notifications at this time.",
                        systemImage: "bell.slash.fill"
                    )
                } else {
                    ForEach(items) { item in
                        Button {
                            Task {
                                try? await container.notificationRepository.markAsRead(notificationId: item.id, userId: userId)
                                await loadNotifications()
                                if let route = item.destinationRoute {
                                    router.navigateToNotificationRoute(route)
                                }
                            }
                        } label: {
                            ContentCard(
                                backgroundColor: item.isRead ? VCColors.surface : VCColors.oceanBlue50,
                                borderColor: item.isRead ? VCColors.border : VCColors.oceanBlue200
                            ) {
                                VStack(alignment: .leading, spacing: VCSpacing.space2) {
                                    HStack {
                                        Badge(item.category.displayLabel, tone: item.isRead ? .neutral : .primary)
                                        Spacer()
                                        if !item.isRead {
                                            Badge("Unread", tone: .secondary)
                                        }
                                    }
                                    Text(item.title)
                                        .font(VCTypography.bodyEmphasis)
                                        .foregroundStyle(VCColors.textDefault)
                                        .multilineTextAlignment(.leading)
                                    Text(item.body)
                                        .font(VCTypography.supporting)
                                        .foregroundStyle(VCColors.textSecondary)
                                        .multilineTextAlignment(.leading)
                                    Text(item.createdAt)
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
        .navigationTitle("Notifications")
        .navigationBarTitleDisplayMode(.inline)
        .refreshable {
            await loadNotifications()
        }
        .task {
            await loadNotifications()
        }
    }

    private func loadNotifications() async {
        items = (try? await container.notificationRepository.fetchNotifications(userId: userId)) ?? []
        await session.refreshUnreadNotifications()
        isLoading = false
    }
}
