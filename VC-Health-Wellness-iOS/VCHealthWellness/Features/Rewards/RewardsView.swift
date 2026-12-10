import SwiftUI

/// Rewards tab displaying active 2027 Wellness Incentive progress, qualification & verification
/// lifecycle status, and historical completed incentive records.
public struct RewardsView: View {
    public let employeeId: String

    @Environment(AppContainer.self) private var container
    @Environment(AppRouter.self) private var router

    @State private var programs: [ProgramWithEdition] = []
    @State private var progressByEdition: [String: IncentiveProgress] = [:]
    @State private var qualificationByEdition: [String: IncentiveQualification] = [:]
    @State private var isLoading = true
    @State private var errorMessage: String? = nil

    public init(employeeId: String) {
        self.employeeId = employeeId
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: VCSpacing.space4) {
                PageHeader(
                    title: "Rewards & Incentives",
                    subtitle: "Qualifying-day progress and official Wellness Team verification"
                )

                if isLoading {
                    LoadingStateView(message: "Loading incentive progress...")
                } else if let errorMessage {
                    ErrorStateView(message: errorMessage) {
                        Task { await loadRewards() }
                    }
                } else {
                    let incentivePrograms = programs.filter { $0.incentive != nil }
                    let active = incentivePrograms.filter { $0.edition.status == .active }
                    let historical = incentivePrograms.filter { $0.edition.status == .closed }

                    if !active.isEmpty {
                        SectionHeader(title: "Active Incentives")
                        ForEach(active) { item in
                            if let progress = progressByEdition[item.edition.id] {
                                IncentiveProgressCard(
                                    edition: item.edition,
                                    progress: progress,
                                    qualification: qualificationByEdition[item.edition.id],
                                    onViewRewards: {
                                        router.push(.rewardDetail(editionId: item.edition.id), on: .rewards)
                                    }
                                )
                            }
                        }
                    }

                    FeedbackBanner(
                        title: "Verification & Distribution Notice",
                        message: "Completing 220 qualifying days satisfies the activity requirement. Official verification is performed by the Ventura County Wellness Team, and financial incentive distribution occurs outside this application.",
                        tone: .neutral,
                        systemImage: "checkmark.seal.fill"
                    )

                    if !historical.isEmpty {
                        SectionHeader(title: "Historical Rewards")
                        ForEach(historical) { item in
                            Button {
                                router.push(.rewardDetail(editionId: item.edition.id), on: .rewards)
                            } label: {
                                ContentCard {
                                    VStack(alignment: .leading, spacing: VCSpacing.space2) {
                                        HStack {
                                            Text(item.edition.name.uppercased())
                                                .font(VCTypography.sectionHeadline)
                                                .foregroundStyle(VCColors.headingOnLight)
                                            Spacer()
                                            if let qual = qualificationByEdition[item.edition.id] {
                                                QualificationStatusBadge(status: qual.status)
                                            }
                                        }
                                        if let progress = progressByEdition[item.edition.id] {
                                            Text("\(progress.qualifyingDays) of \(progress.requiredDays) qualifying days (\(String(format: "%.1f", progress.progressPercent))%)")
                                                .font(VCTypography.bodyEmphasis)
                                                .foregroundStyle(VCColors.textDefault)
                                        }
                                        VerificationStatusBadge(qualification: qualificationByEdition[item.edition.id])
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(VCSpacing.space4)
        }
        .background(VCColors.canvas)
        .navigationTitle("Rewards")
        .navigationBarTitleDisplayMode(.inline)
        .refreshable {
            await loadRewards()
        }
        .task(id: employeeId) {
            await loadRewards()
        }
    }

    private func loadRewards() async {
        isLoading = true
        errorMessage = nil
        do {
            let loaded = try await container.programRepository.fetchProgramsWithEditions(employeeId: employeeId)
            programs = loaded
            var pMap: [String: IncentiveProgress] = [:]
            var qMap: [String: IncentiveQualification] = [:]
            for item in loaded where item.incentive != nil {
                if let p = try? await container.incentiveRepository.fetchIncentiveProgress(employeeId: employeeId, editionId: item.edition.id) {
                    pMap[item.edition.id] = p
                }
                if let q = try? await container.incentiveRepository.fetchQualification(employeeId: employeeId, editionId: item.edition.id) {
                    qMap[item.edition.id] = q
                }
            }
            progressByEdition = pMap
            qualificationByEdition = qMap
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}
