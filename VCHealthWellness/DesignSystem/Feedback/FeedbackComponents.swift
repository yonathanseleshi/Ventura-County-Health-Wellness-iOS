import SwiftUI

public struct PrototypeBanner: View {
    public var simulatedDateLabel: String
    public var isNativeHealthKitDevMode: Bool

    public init(simulatedDateLabel: String = "July 15, 2027", isNativeHealthKitDevMode: Bool = false) {
        self.simulatedDateLabel = simulatedDateLabel
        self.isNativeHealthKitDevMode = isNativeHealthKitDevMode
    }

    public var body: some View {
        HStack(alignment: .top, spacing: VCSpacing.space2) {
            Image(systemName: isNativeHealthKitDevMode ? "heart.text.square.fill" : "info.circle.fill")
                .foregroundStyle(isNativeHealthKitDevMode ? VCColors.forestGreen : VCColors.oceanBlue)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(isNativeHealthKitDevMode ? "NATIVE HEALTHKIT DIAGNOSTIC MODE (LOCAL-ONLY)" : "DEMONSTRATION PROTOTYPE · SYNTHETIC DATA")
                    .font(VCTypography.caption.weight(.bold))
                    .foregroundStyle(VCColors.textDefault)
                Text(
                    isNativeHealthKitDevMode
                        ? "Isolated local device Apple Health inspection using device clock. Does not mutate synthetic employee data or upload externally."
                        : "Simulated Date: \(simulatedDateLabel) (America/Los_Angeles). Records shown are synthetic fixtures, not your personal Apple Health data."
                )
                .font(VCTypography.caption)
                .foregroundStyle(VCColors.textSecondary)
            }
        }
        .padding(VCSpacing.space3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(isNativeHealthKitDevMode ? VCColors.forestGreen50 : VCColors.sunYellow50)
        .clipShape(RoundedRectangle(cornerRadius: VCRadius.md, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: VCRadius.md, style: .continuous)
                .stroke(isNativeHealthKitDevMode ? VCColors.forestGreen200 : VCColors.sunYellow200, lineWidth: 1)
        )
    }
}

public struct FeedbackBanner: View {
    public let title: String
    public var message: String
    public var tone: VCStatusTone
    public var systemImage: String

    public init(title: String, message: String, tone: VCStatusTone = .primary, systemImage: String = "info.circle.fill") {
        self.title = title
        self.message = message
        self.tone = tone
        self.systemImage = systemImage
    }

    public var body: some View {
        HStack(alignment: .top, spacing: VCSpacing.space3) {
            Image(systemName: systemImage)
                .foregroundStyle(tone.foreground)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: VCSpacing.space1) {
                Text(title)
                    .font(VCTypography.bodyEmphasis)
                    .foregroundStyle(VCColors.textDefault)
                Text(message)
                    .font(VCTypography.supporting)
                    .foregroundStyle(VCColors.textSecondary)
            }
        }
        .padding(VCSpacing.space3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(tone.background)
        .clipShape(RoundedRectangle(cornerRadius: VCRadius.md, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: VCRadius.md, style: .continuous)
                .stroke(tone.border, lineWidth: 1)
        )
    }
}

public struct LoadingStateView: View {
    public var message: String

    public init(message: String = "Loading wellness information...") {
        self.message = message
    }

    public var body: some View {
        VStack(spacing: VCSpacing.space3) {
            ProgressView()
                .tint(VCColors.primary)
            Text(message)
                .font(VCTypography.supporting)
                .foregroundStyle(VCColors.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(VCSpacing.space6)
    }
}

public struct EmptyStateView: View {
    public let title: String
    public let message: String
    public var systemImage: String
    public var actionTitle: String?
    public var action: (() -> Void)?

    public init(
        title: String,
        message: String,
        systemImage: String = "tray.fill",
        actionTitle: String? = nil,
        action: (() -> Void)? = nil
    ) {
        self.title = title
        self.message = message
        self.systemImage = systemImage
        self.actionTitle = actionTitle
        self.action = action
    }

    public var body: some View {
        ContentCard(backgroundColor: VCColors.surfaceSubtle, borderColor: VCColors.border) {
            VStack(spacing: VCSpacing.space3) {
                Image(systemName: systemImage)
                    .font(.title)
                    .foregroundStyle(VCColors.oceanBlue)
                    .accessibilityHidden(true)
                Text(title)
                    .font(VCTypography.sectionHeadline)
                    .foregroundStyle(VCColors.textDefault)
                    .multilineTextAlignment(.center)
                Text(message)
                    .font(VCTypography.supporting)
                    .foregroundStyle(VCColors.textSecondary)
                    .multilineTextAlignment(.center)
                if let actionTitle, let action {
                    PrimaryButton(title: actionTitle, action: action)
                }
            }
            .frame(maxWidth: .infinity)
        }
    }
}

public struct ErrorStateView: View {
    public let title: String
    public let message: String
    public var retryAction: (() -> Void)?

    public init(title: String = "Unable to Load Information", message: String, retryAction: (() -> Void)? = nil) {
        self.title = title
        self.message = message
        self.retryAction = retryAction
    }

    public var body: some View {
        ContentCard(backgroundColor: VCColors.sunYellow50, borderColor: VCColors.sunYellow200) {
            VStack(alignment: .leading, spacing: VCSpacing.space3) {
                HStack(spacing: VCSpacing.space2) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(VCColors.black)
                        .accessibilityHidden(true)
                    Text(title)
                        .font(VCTypography.sectionHeadline)
                        .foregroundStyle(VCColors.textDefault)
                }
                Text(message)
                    .font(VCTypography.supporting)
                    .foregroundStyle(VCColors.textSecondary)
                if let retryAction {
                    PrimaryButton(title: "Try Again", systemImage: "arrow.clockwise", action: retryAction)
                }
            }
        }
    }
}

public struct OfflineStateView: View {
    public var pendingCount: Int
    public var onRetry: (() -> Void)?

    public init(pendingCount: Int = 0, onRetry: (() -> Void)? = nil) {
        self.pendingCount = pendingCount
        self.onRetry = onRetry
    }

    public var body: some View {
        FeedbackBanner(
            title: "Offline Mode Active (Simulated)",
            message: pendingCount > 0
                ? "\(pendingCount) activity batch(es) queued locally and will upload automatically when connectivity returns."
                : "Viewing last known validated activity. Synchronization will resume when connected.",
            tone: .accent,
            systemImage: "wifi.slash"
        )
    }
}

public struct PendingStateView: View {
    public let title: String
    public let detail: String

    public init(title: String = "Pending Validation", detail: String) {
        self.title = title
        self.detail = detail
    }

    public var body: some View {
        FeedbackBanner(title: title, message: detail, tone: .primary, systemImage: "clock.fill")
    }
}
