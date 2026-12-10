import SwiftUI

/// Detailed inspection of a single calendar day's activity, provenance, excluded manual steps,
/// validation state, revision history, and recovery guidance.
public struct DailyActivityDetailView: View {
    public let employeeId: String
    public let date: DateOnly

    @Environment(AppContainer.self) private var container
    @Environment(AppRouter.self) private var router

    @State private var summary: DailyActivitySummary? = nil
    @State private var revisions: [DailyActivityRevision] = []
    @State private var dailyThreshold: Int = 5000
    @State private var isLoading = true

    public init(employeeId: String, date: DateOnly) {
        self.employeeId = employeeId
        self.date = date
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: VCSpacing.space4) {
                let state = ActivityIncentiveRules.determineActivityCoverageState(
                    summary,
                    threshold: dailyThreshold,
                    evaluationDate: container.clock.today,
                    dateOverride: date
                )

                PageHeader(title: date.formattedLong(), subtitle: state.label)

                if isLoading {
                    LoadingStateView(message: "Loading day detail...")
                } else {
                    ContentCard(backgroundColor: VCColors.surface, borderColor: VCColors.oceanBlue200) {
                        VStack(alignment: .leading, spacing: VCSpacing.space3) {
                            HStack {
                                StatusLabel(
                                    text: state.label,
                                    systemImage: state.systemSymbolName,
                                    tone: state == .qualifying ? .secondary : (state == .missing || state == .pendingValidation ? .accent : .primary)
                                )
                                Spacer()
                                Text("Threshold: \(dailyThreshold.formatted())")
                                    .font(VCTypography.caption)
                                    .foregroundStyle(VCColors.textMuted)
                            }

                            VCDivider()

                            detailRow("Eligible Steps", summary?.eligibleCount.map { $0.formatted() } ?? "Unavailable")
                            detailRow("Recorded Steps", summary?.recordedCount.map { $0.formatted() } ?? "Unavailable")
                            detailRow("Excluded Manual Steps", "\(summary?.excludedManualCount ?? 0)")
                            detailRow("Validation Status", summary?.validationStatus.rawValue.replacingOccurrences(of: "_", with: " ").capitalized ?? "Unresolved")
                            detailRow("Coverage Status", summary?.coverageStatus.rawValue.replacingOccurrences(of: "_", with: " ").capitalized ?? "Missing")
                            detailRow("Source Summary", summary?.sourceSummary ?? "No synchronized source")
                            detailRow("Last Synchronized", summary?.lastSyncAt ?? "Not synchronized")
                        }
                    }

                    if let excluded = summary?.excludedManualCount, excluded > 0 {
                        FeedbackBanner(
                            title: "Manually Entered Steps Excluded",
                            message: "\(excluded.formatted()) manually entered step(s) detected via Apple Health metadata were excluded from official incentive qualification per County policy.",
                            tone: .accent,
                            systemImage: "exclamationmark.triangle.fill"
                        )
                    }

                    if state == .missing {
                        FeedbackBanner(
                            title: "Missing Activity Data",
                            message: "No step records were synchronized for this date. Missing days are never treated as zero. Run Historical Activity Recovery in Health Connections if steps exist in Apple Health.",
                            tone: .accent,
                            systemImage: "questionmark.circle.fill"
                        )
                        PrimaryButton(title: "Open Health Connections", systemImage: "heart.text.square.fill") {
                            router.push(.healthConnections)
                        }
                    } else if state == .pendingValidation {
                        PendingStateView(
                            title: "Pending Overlap Reconciliation",
                            detail: "Recorded steps are currently being reconciled across connected wearable sources before official eligibility is finalized."
                        )
                    } else if state == .confirmedZero {
                        FeedbackBanner(
                            title: "Confirmed Zero Activity",
                            message: "A connected source confirmed zero steps on this calendar day. Confirmed zero is distinct from missing synchronization data.",
                            tone: .neutral,
                            systemImage: "minus.circle.fill"
                        )
                    }

                    if !revisions.isEmpty {
                        ContentCard {
                            VStack(alignment: .leading, spacing: VCSpacing.space2) {
                                Text("CALCULATION REVISION HISTORY")
                                    .font(VCTypography.sectionHeadline)
                                    .foregroundStyle(VCColors.headingOnLight)
                                ForEach(revisions) { rev in
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("Revision \(rev.revision) · Policy \(rev.policyVersion)")
                                            .font(VCTypography.caption.weight(.bold))
                                        Text(rev.reason)
                                            .font(VCTypography.supporting)
                                            .foregroundStyle(VCColors.textSecondary)
                                        Text("Previous: \(rev.previousEligibleCount?.formatted() ?? "—") → New: \(rev.newEligibleCount?.formatted() ?? "—")")
                                            .font(VCTypography.caption.monospacedDigit())
                                            .foregroundStyle(VCColors.textMuted)
                                    }
                                    VCDivider()
                                }
                            }
                        }
                    }
                }
            }
            .padding(VCSpacing.space4)
        }
        .background(VCColors.canvas)
        .navigationTitle("Daily Detail")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            if let active = try? await container.programRepository.fetchActiveEditionAndIncentive(employeeId: employeeId) {
                dailyThreshold = active.incentive.ruleVersion.dailyThreshold
            }
            summary = try? await container.activityRepository.fetchDailyActivity(employeeId: employeeId, date: date)
            if let id = summary?.id {
                revisions = (try? await container.activityRepository.fetchRevisions(dailySummaryId: id)) ?? []
            }
            isLoading = false
        }
    }

    private func detailRow(_ label: String, _ value: String) -> some View {
        HStack(alignment: .top) {
            Text(label)
                .font(VCTypography.caption)
                .foregroundStyle(VCColors.textSecondary)
            Spacer()
            Text(value)
                .font(VCTypography.caption.weight(.semibold).monospacedDigit())
                .foregroundStyle(VCColors.textDefault)
                .multilineTextAlignment(.trailing)
        }
    }
}
