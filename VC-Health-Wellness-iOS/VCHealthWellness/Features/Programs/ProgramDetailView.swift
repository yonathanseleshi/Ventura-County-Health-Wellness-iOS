import SwiftUI

public struct ProgramDetailView: View {
    public let employeeId: String
    public let editionId: String

    @Environment(AppContainer.self) private var container
    @Environment(AppRouter.self) private var router

    @State private var item: ProgramWithEdition? = nil
    @State private var progress: IncentiveProgress? = nil
    @State private var qualification: IncentiveQualification? = nil
    @State private var isLoading = true
    @State private var errorMessage: String? = nil

    public init(employeeId: String, editionId: String) {
        self.employeeId = employeeId
        self.editionId = editionId
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: VCSpacing.space4) {
                if isLoading {
                    LoadingStateView(message: "Loading program details...")
                } else if let errorMessage {
                    ErrorStateView(message: errorMessage)
                } else if let item {
                    PageHeader(title: item.edition.name, subtitle: item.program.ownerUnit)

                    HStack(spacing: VCSpacing.space2) {
                        ProgramStatusBadge(status: item.edition.status)
                        if let participation = item.participation {
                            Badge("Participation: \(participation.enrollmentStatus.capitalized) (Demo)", tone: .primary)
                        }
                    }

                    ContentCard {
                        Text(item.program.description)
                            .font(VCTypography.body)
                            .foregroundStyle(VCColors.textDefault)
                    }

                    ProgramRequirementList(edition: item.edition, incentive: item.incentive)

                    if let progress, progress.isValid {
                        IncentiveProgressCard(
                            edition: item.edition,
                            progress: progress,
                            qualification: qualification,
                            onViewRewards: {
                                router.push(.rewardDetail(editionId: item.edition.id), on: .programs)
                            }
                        )
                    }
                }
            }
            .padding(VCSpacing.space4)
        }
        .background(VCColors.canvas)
        .navigationTitle("Program Detail")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            do {
                let detail = try await container.programRepository.fetchProgramDetail(editionId: editionId, employeeId: employeeId)
                item = detail
                if detail.incentive != nil {
                    progress = try? await container.incentiveRepository.fetchIncentiveProgress(employeeId: employeeId, editionId: editionId)
                    qualification = try? await container.incentiveRepository.fetchQualification(employeeId: employeeId, editionId: editionId)
                }
            } catch {
                errorMessage = error.localizedDescription
            }
            isLoading = false
        }
    }
}
