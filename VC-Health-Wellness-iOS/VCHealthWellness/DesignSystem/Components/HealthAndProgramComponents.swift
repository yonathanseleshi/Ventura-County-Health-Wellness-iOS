import SwiftUI

// MARK: - Health Components

public struct HealthAvailabilityIndicator: View {
    public let isAvailable: Bool

    public var body: some View {
        StatusLabel(
            text: isAvailable ? "Apple Health Available" : "Apple Health Unavailable",
            systemImage: isAvailable ? "heart.text.square.fill" : "exclamationmark.triangle.fill",
            tone: isAvailable ? .secondary : .accent
        )
    }
}

public struct HealthConnectionStatusView: View {
    public let observedState: ObservedHealthAccessState

    public var body: some View {
        let tone: VCStatusTone = switch observedState {
        case .activityReceived: .secondary
        case .authorizationRequestCompleted: .primary
        case .setupRequired, .noActivityReturned, .retrievalFailed, .healthKitUnavailable: .accent
        case .statusUnknown: .neutral
        }
        StatusLabel(text: observedState.displayLabel, systemImage: "heart.fill", tone: tone)
    }
}

public struct SynchronizationStatusView: View {
    public let status: HealthSyncStatus

    public var body: some View {
        let tone: VCStatusTone = switch status {
        case .recentlySynced, .activityReceived: .secondary
        case .syncPending: .primary
        case .syncDelayed, .syncFailed, .historicalAccessLimited, .setupRequired: .accent
        case .statusUnavailable: .neutral
        }
        StatusLabel(text: status.displayLabel, systemImage: "arrow.triangle.2.circlepath", tone: tone)
    }
}

public struct LastSynchronizationDisplay: View {
    public let connection: HealthConnection

    public var body: some View {
        VStack(alignment: .leading, spacing: VCSpacing.space2) {
            timestampRow(label: "Last Apple Health Retrieval", value: connection.lastNativeRetrievalAt ?? "Not yet retrieved")
            timestampRow(label: "Last Backend Upload", value: connection.lastBackendUploadAt ?? "Not yet uploaded")
            timestampRow(label: "Last Backend Validation", value: connection.lastBackendValidationAt ?? "Pending")
            timestampRow(label: "Last App Refresh", value: connection.lastAppRefreshAt ?? "Unavailable")
        }
    }

    private func timestampRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(VCTypography.caption)
                .foregroundStyle(VCColors.textSecondary)
            Spacer()
            Text(value)
                .font(VCTypography.caption.monospacedDigit())
                .foregroundStyle(VCColors.textDefault)
                .lineLimit(1)
        }
    }
}

public struct SyncNowButton: View {
    public let isSyncing: Bool
    public let isSyntheticMode: Bool
    public let action: () -> Void

    public var body: some View {
        PrimaryButton(
            title: isSyncing ? "Synchronizing..." : (isSyntheticMode ? "Sync Now (Simulated)" : "Sync Now"),
            systemImage: "arrow.triangle.2.circlepath",
            isLoading: isSyncing,
            accessibilityID: AccessibilityID.healthSyncNow,
            action: action
        )
    }
}

public struct PendingUploadIndicator: View {
    public let pendingBatchCount: Int

    public var body: some View {
        if pendingBatchCount > 0 {
            FeedbackBanner(
                title: "Pending Local Activity",
                message: "\(pendingBatchCount) local batch(es) waiting to upload to the platform backend.",
                tone: .accent,
                systemImage: "icloud.and.arrow.up.fill"
            )
        }
    }
}

public struct HealthPlatformCard: View {
    public let connection: HealthConnection?
    public let isSyncing: Bool
    public let isSyntheticMode: Bool
    public let onSyncNow: () -> Void
    public let onOpenConnections: () -> Void

    public var body: some View {
        ContentCard(backgroundColor: VCColors.surface, borderColor: VCColors.border) {
            VStack(alignment: .leading, spacing: VCSpacing.space3) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("APPLE HEALTH CONNECTION")
                            .font(VCTypography.sectionHeadline)
                            .foregroundStyle(VCColors.headingOnLight)
                        Text(connection?.provider.displayName ?? "Apple Health")
                            .font(VCTypography.caption)
                            .foregroundStyle(VCColors.textSecondary)
                    }
                    Spacer()
                    if let connection {
                        SynchronizationStatusView(status: connection.syncStatus)
                    }
                }

                if let connection {
                    PendingUploadIndicator(pendingBatchCount: connection.pendingLocalBatchCount)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Last Native Retrieval: \(connection.lastNativeRetrievalAt ?? "Not retrieved")")
                            .font(VCTypography.caption)
                            .foregroundStyle(VCColors.textSecondary)
                        Text("Last Backend Sync: \(connection.lastBackendUploadAt ?? "Not synced")")
                            .font(VCTypography.caption)
                            .foregroundStyle(VCColors.textMuted)
                    }
                }

                HStack(spacing: VCSpacing.space2) {
                    SyncNowButton(isSyncing: isSyncing, isSyntheticMode: isSyntheticMode, action: onSyncNow)
                    SecondaryButton(title: "Manage", action: onOpenConnections)
                }
            }
        }
        .accessibilityIdentifier(AccessibilityID.dashboardHealthSummary)
    }
}

public struct ActivitySourceRow: View {
    public let source: ActivitySource

    public var body: some View {
        HStack(spacing: VCSpacing.space3) {
            Image(systemName: iconName)
                .foregroundStyle(VCColors.oceanBlue)
                .frame(width: 24)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(source.displayName)
                    .font(VCTypography.bodyEmphasis)
                    .foregroundStyle(VCColors.textDefault)
                Text("Bundle: \(source.originatingAppId) · Last seen \(source.lastSeenAt)")
                    .font(VCTypography.caption)
                    .foregroundStyle(VCColors.textMuted)
                    .lineLimit(1)
            }
            Spacer()
            Badge(
                source.eligibilityDisposition.rawValue.replacingOccurrences(of: "_", with: " ").capitalized,
                tone: source.eligibilityDisposition == .accepted ? .secondary : .accent
            )
        }
        .padding(.vertical, VCSpacing.space2)
    }

    private var iconName: String {
        switch source.sourceType {
        case .watch: return "applewatch"
        case .phone: return "iphone"
        case .wearableCompanion: return "waveform.path.ecg"
        }
    }
}

public struct HistoricalCoverageCard: View {
    public let coverage: SyncCoverage
    public let onRunRecovery: () -> Void

    public var body: some View {
        ContentCard(backgroundColor: VCColors.oceanBlue50, borderColor: VCColors.oceanBlue200) {
            VStack(alignment: .leading, spacing: VCSpacing.space3) {
                Text("365-DAY HISTORICAL COVERAGE")
                    .font(VCTypography.sectionHeadline)
                    .foregroundStyle(VCColors.headingOnLight)
                Text("\(coverage.requestedRangeStart.formattedLong()) – \(coverage.requestedRangeEnd.formattedLong())")
                    .font(VCTypography.caption)
                    .foregroundStyle(VCColors.textSecondary)

                HStack(spacing: VCSpacing.space3) {
                    MetricCard(title: "Covered Days", value: "\(coverage.coveredDays)", tone: .neutral)
                    MetricCard(title: "Missing Days", value: "\(coverage.missingDaysCount)", tone: coverage.missingDaysCount > 0 ? .accent : .secondary)
                }

                PrimaryButton(
                    title: "Retrieve Historical Activity",
                    systemImage: "clock.arrow.circlepath",
                    accessibilityID: AccessibilityID.healthHistoricalSync,
                    action: onRunRecovery
                )
            }
        }
    }
}

public struct SynchronizationHistoryRow: View {
    public let run: SyncRun

    public var body: some View {
        VStack(alignment: .leading, spacing: VCSpacing.space1) {
            HStack {
                Text(run.mode.displayLabel)
                    .font(VCTypography.bodyEmphasis)
                    .foregroundStyle(VCColors.textDefault)
                Spacer()
                Badge(
                    run.status.rawValue.capitalized,
                    tone: run.status == .succeeded ? .secondary : (run.status == .failed ? .accent : .primary)
                )
            }
            Text("Range: \(run.requestedStart.formattedShortMonthDay()) – \(run.requestedEnd.formattedShortMonthDay()) · Started \(run.startedAt)")
                .font(VCTypography.caption)
                .foregroundStyle(VCColors.textSecondary)
            Text("Retrieved: \(run.retrievedCount) · Accepted: \(run.acceptedCount) · Excluded manual: \(run.rejectedManualCount)\(run.isSyntheticDemoRun ? " · Simulated" : "")")
                .font(VCTypography.caption)
                .foregroundStyle(VCColors.textMuted)
            if let errorCode = run.errorCode {
                Text("Error Code: \(errorCode)")
                    .font(VCTypography.caption.weight(.semibold))
                    .foregroundStyle(VCColors.textDefault)
            }
        }
        .padding(.vertical, VCSpacing.space2)
    }
}

public struct HealthSetupGuidanceCard: View {
    public let title: String
    public let steps: [String]
    public var isPlaceholder: Bool

    public init(title: String, steps: [String], isPlaceholder: Bool = false) {
        self.title = title
        self.steps = steps
        self.isPlaceholder = isPlaceholder
    }

    public var body: some View {
        ContentCard(backgroundColor: VCColors.surface, borderColor: VCColors.border) {
            VStack(alignment: .leading, spacing: VCSpacing.space2) {
                HStack {
                    Text(title.uppercased())
                        .font(VCTypography.sectionHeadline)
                        .foregroundStyle(VCColors.headingOnLight)
                    if isPlaceholder {
                        Spacer()
                        Badge("Placeholder", tone: .accent)
                    }
                }
                ForEach(Array(steps.enumerated()), id: \.offset) { idx, step in
                    HStack(alignment: .top, spacing: VCSpacing.space2) {
                        Text("\(idx + 1).")
                            .font(VCTypography.caption.weight(.bold))
                            .foregroundStyle(VCColors.oceanBlue)
                        Text(step)
                            .font(VCTypography.supporting)
                            .foregroundStyle(VCColors.textSecondary)
                    }
                }
            }
        }
    }
}

// MARK: - Program & Incentive Components

public struct ProgramStatusBadge: View {
    public let status: ProgramLifecycleStatus

    public var body: some View {
        let tone: VCStatusTone = switch status {
        case .active: .secondary
        case .upcoming: .primary
        case .closed, .archived, .draft: .neutral
        }
        Badge(status.displayLabel, tone: tone)
    }
}

public struct QualificationStatusBadge: View {
    public let status: IncentiveQualificationStatus

    public var body: some View {
        let tone: VCStatusTone = switch status {
        case .verifiedQualification, .finalApproved, .activityRequirementAchieved: .secondary
        case .inProgress: .primary
        case .pendingVerification: .accent
        case .notStarted: .neutral
        }
        StatusLabel(text: status.displayLabel, systemImage: "trophy.fill", tone: tone)
    }
}

public struct VerificationStatusBadge: View {
    public let qualification: IncentiveQualification?

    public var body: some View {
        if let qualification {
            let text = qualification.verifiedAt != nil
                ? "Verified by Wellness Team"
                : (qualification.status == .pendingVerification ? "Pending Wellness Team Verification" : "Verification Not Yet Required")
            StatusLabel(
                text: text,
                systemImage: qualification.verifiedAt != nil ? "checkmark.seal.fill" : "clock.fill",
                tone: qualification.verifiedAt != nil ? .secondary : .neutral
            )
        } else {
            StatusLabel(text: "Provisional Progress Only", systemImage: "info.circle.fill", tone: .neutral)
        }
    }
}

public struct QualifyingDayCounter: View {
    public let completedDays: Int
    public let requiredDays: Int
    public let remainingDays: Int

    public var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: VCSpacing.space2) {
            Text("\(completedDays)")
                .font(VCTypography.primaryMetric)
                .foregroundStyle(VCColors.oceanBlue)
            Text("of \(requiredDays) qualifying days")
                .font(VCTypography.bodyEmphasis)
                .foregroundStyle(VCColors.textDefault)
            Spacer()
            Text("\(remainingDays) left")
                .font(VCTypography.caption.weight(.bold))
                .foregroundStyle(VCColors.forestGreen)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(completedDays) of \(requiredDays) qualifying days completed, \(remainingDays) remaining.")
        .accessibilityIdentifier(AccessibilityID.rewardsQualifyingDays)
    }
}

public struct IncentiveProgressBar: View {
    public let percent: Double

    public var body: some View {
        VStack(alignment: .leading, spacing: VCSpacing.space1) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Rectangle()
                        .fill(VCColors.oceanBlue100)
                    Rectangle()
                        .fill(percent >= 100 ? VCColors.forestGreen : VCColors.oceanBlue)
                        .frame(width: geo.size.width * min(1.0, max(0.0, percent / 100.0)))
                }
            }
            .frame(height: 12)
            .clipShape(RoundedRectangle(cornerRadius: VCRadius.sm, style: .continuous))

            HStack {
                Text("\(String(format: "%.2f", percent))% Complete")
                    .font(VCTypography.caption.weight(.semibold))
                    .foregroundStyle(VCColors.oceanBlue)
                Spacer()
                Text("100% Target")
                    .font(VCTypography.caption)
                    .foregroundStyle(VCColors.textMuted)
            }
        }
    }
}

/// Light-tinted Incentive Progress Card following stakeholder direction (no dark Ocean Blue cards).
public struct IncentiveProgressCard: View {
    public let edition: ProgramEdition
    public let progress: IncentiveProgress
    public let qualification: IncentiveQualification?
    public let onViewRewards: (() -> Void)?

    public init(
        edition: ProgramEdition,
        progress: IncentiveProgress,
        qualification: IncentiveQualification?,
        onViewRewards: (() -> Void)? = nil
    ) {
        self.edition = edition
        self.progress = progress
        self.qualification = qualification
        self.onViewRewards = onViewRewards
    }

    public var body: some View {
        ContentCard(
            backgroundColor: VCColors.oceanBlue50,
            borderColor: VCColors.oceanBlue200,
            accentBarColor: VCColors.sunYellow
        ) {
            VStack(alignment: .leading, spacing: VCSpacing.space3) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(edition.name.uppercased())
                            .font(VCTypography.sectionHeadline)
                            .foregroundStyle(VCColors.headingOnLight)
                        Text("\(edition.startDate.formattedLong()) – \(edition.endDate.formattedLong())")
                            .font(VCTypography.caption)
                            .foregroundStyle(VCColors.textSecondary)
                    }
                    Spacer()
                    if let qualification {
                        QualificationStatusBadge(status: qualification.status)
                    }
                }

                QualifyingDayCounter(
                    completedDays: progress.qualifyingDays,
                    requiredDays: progress.requiredDays,
                    remainingDays: progress.remainingDays
                )

                IncentiveProgressBar(percent: progress.progressPercent)

                HStack {
                    Text("Daily Requirement: \(progress.dailyThreshold.formatted())+ steps")
                        .font(VCTypography.caption)
                        .foregroundStyle(VCColors.textSecondary)
                    Spacer()
                    Text("\(progress.programDaysRemaining) program days left")
                        .font(VCTypography.caption.weight(.semibold))
                        .foregroundStyle(VCColors.textDefault)
                }

                if let onViewRewards {
                    SecondaryButton(
                        title: "View Rewards & Verification",
                        systemImage: "trophy.fill",
                        accessibilityID: AccessibilityID.dashboardViewRewards,
                        action: onViewRewards
                    )
                }
            }
        }
        .accessibilityIdentifier(AccessibilityID.dashboardIncentiveProgress)
    }
}

public struct WellnessProgramCard: View {
    public let item: ProgramWithEdition
    public let progress: IncentiveProgress?

    public var body: some View {
        ContentCard(backgroundColor: VCColors.surface, borderColor: VCColors.border) {
            VStack(alignment: .leading, spacing: VCSpacing.space2) {
                HStack {
                    Text(item.edition.name.uppercased())
                        .font(VCTypography.sectionHeadline)
                        .foregroundStyle(VCColors.headingOnLight)
                    Spacer()
                    ProgramStatusBadge(status: item.edition.status)
                }
                Text(item.program.description)
                    .font(VCTypography.supporting)
                    .foregroundStyle(VCColors.textSecondary)
                    .lineLimit(3)
                Text("\(item.edition.startDate.formattedLong()) – \(item.edition.endDate.formattedLong()) · \(item.edition.totalProgramDays) days")
                    .font(VCTypography.caption)
                    .foregroundStyle(VCColors.textMuted)
                if let progress, progress.isValid {
                    IncentiveProgressBar(percent: progress.progressPercent)
                }
            }
        }
    }
}

public struct ProgramRequirementList: View {
    public let edition: ProgramEdition
    public let incentive: IncentiveDefinition?

    public var body: some View {
        ContentCard(backgroundColor: VCColors.surface, borderColor: VCColors.border) {
            VStack(alignment: .leading, spacing: VCSpacing.space2) {
                Text("PROGRAM REQUIREMENTS")
                    .font(VCTypography.sectionHeadline)
                    .foregroundStyle(VCColors.headingOnLight)
                requirementRow(label: "Program Period", value: "\(edition.startDate.formattedLong()) – \(edition.endDate.formattedLong())")
                requirementRow(label: "Total Calendar Days", value: "\(edition.totalProgramDays) inclusive days")
                if let rule = incentive?.ruleVersion {
                    requirementRow(label: "Daily Eligible Steps", value: "\(rule.dailyThreshold.formatted())+ validated steps")
                    requirementRow(label: "Required Qualifying Days", value: "\(rule.requiredQualifyingDays) distinct days")
                    requirementRow(label: "Rule Version", value: "v\(rule.version) (\(rule.approvalStatus.capitalized))")
                }
                requirementRow(label: "Eligible Population", value: edition.eligibilitySummary)
                requirementRow(label: "Time Zone", value: edition.timezone)
            }
        }
    }

    private func requirementRow(label: String, value: String) -> some View {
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
