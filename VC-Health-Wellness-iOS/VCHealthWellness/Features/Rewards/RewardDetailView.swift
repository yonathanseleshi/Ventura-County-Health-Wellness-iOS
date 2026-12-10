import SwiftUI

public struct RewardDetailView: View {
    public let employeeId: String
    public let editionId: String

    @Environment(AppContainer.self) private var container

    @State private var item: ProgramWithEdition? = nil
    @State private var progress: IncentiveProgress? = nil
    @State private var qualification: IncentiveQualification? = nil
    @State private var recentQualifyingDates: [DateOnly] = []
    @State private var isLoading = true

    public init(employeeId: String, editionId: String) {
        self.employeeId = employeeId
        self.editionId = editionId
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: VCSpacing.space4) {
                if isLoading {
                    LoadingStateView(message: "Loading incentive detail...")
                } else if let item, let progress {
                    PageHeader(title: item.incentive?.name ?? item.edition.name, subtitle: item.edition.name)

                    IncentiveProgressCard(
                        edition: item.edition,
                        progress: progress,
                        qualification: qualification,
                        onViewRewards: nil
                    )

                    ContentCard {
                        VStack(alignment: .leading, spacing: VCSpacing.space2) {
                            Text("QUALIFICATION LIFECYCLE")
                                .font(VCTypography.sectionHeadline)
                                .foregroundStyle(VCColors.headingOnLight)
                            VerificationStatusBadge(qualification: qualification)
                            if let summary = item.incentive?.rewardSummary {
                                Text(summary)
                                    .font(VCTypography.supporting)
                                    .foregroundStyle(VCColors.textSecondary)
                            }
                            if let verifiedBy = qualification?.verifiedBy, let verifiedAt = qualification?.verifiedAt {
                                Text("Verified by \(verifiedBy) on \(verifiedAt)")
                                    .font(VCTypography.caption)
                                    .foregroundStyle(VCColors.textMuted)
                            }
                        }
                    }

                    ProgramRequirementList(edition: item.edition, incentive: item.incentive)

                    if !recentQualifyingDates.isEmpty {
                        ContentCard {
                            VStack(alignment: .leading, spacing: VCSpacing.space2) {
                                Text("RECENT QUALIFYING DAYS")
                                    .font(VCTypography.sectionHeadline)
                                    .foregroundStyle(VCColors.headingOnLight)
                                ForEach(recentQualifyingDates.suffix(10).reversed(), id: \.self) { date in
                                    HStack {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(VCColors.forestGreen)
                                            .accessibilityHidden(true)
                                        Text(date.formattedLong())
                                            .font(VCTypography.supporting)
                                        Spacer()
                                        Text("\(progress.dailyThreshold.formatted())+ steps")
                                            .font(VCTypography.caption)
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
        .navigationTitle("Reward Detail")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            item = try? await container.programRepository.fetchProgramDetail(editionId: editionId, employeeId: employeeId)
            progress = try? await container.incentiveRepository.fetchIncentiveProgress(employeeId: employeeId, editionId: editionId)
            qualification = try? await container.incentiveRepository.fetchQualification(employeeId: employeeId, editionId: editionId)
            if let edition = item?.edition, let rule = item?.incentive?.ruleVersion {
                let records = (try? await container.activityRepository.fetchAllDailyActivities(employeeId: employeeId)) ?? []
                recentQualifyingDates = ActivityIncentiveRules.countDistinctQualifyingDates(
                    records: records,
                    startDate: edition.startDate,
                    endDate: edition.endDate,
                    evaluationDate: container.clock.today,
                    threshold: rule.dailyThreshold
                ).qualifyingDates
            }
            isLoading = false
        }
    }
}
