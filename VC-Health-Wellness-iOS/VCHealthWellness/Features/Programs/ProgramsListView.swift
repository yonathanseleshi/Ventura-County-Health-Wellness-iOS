import SwiftUI

/// Programs tab displaying Active, Upcoming, and Historical County Wellness Programs.
public struct ProgramsListView: View {
    public let employeeId: String

    @Environment(AppContainer.self) private var container
    @Environment(AppRouter.self) private var router

    @State private var items: [ProgramWithEdition] = []
    @State private var progressByEdition: [String: IncentiveProgress] = [:]
    @State private var isLoading = true
    @State private var errorMessage: String? = nil

    public init(employeeId: String) {
        self.employeeId = employeeId
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: VCSpacing.space4) {
                PageHeader(
                    title: "Wellness Programs",
                    subtitle: "County-sponsored active, upcoming, and historical programs"
                )

                if isLoading {
                    LoadingStateView(message: "Loading wellness programs...")
                } else if let errorMessage {
                    ErrorStateView(message: errorMessage) {
                        Task { await loadPrograms() }
                    }
                } else {
                    programSection(title: "Active Programs", list: items.filter { $0.edition.status == .active })
                    programSection(title: "Upcoming Programs", list: items.filter { $0.edition.status == .upcoming })
                    programSection(title: "Historical Programs", list: items.filter { $0.edition.status == .closed || $0.edition.status == .archived })
                }
            }
            .padding(VCSpacing.space4)
        }
        .background(VCColors.canvas)
        .navigationTitle("Programs")
        .navigationBarTitleDisplayMode(.inline)
        .accessibilityIdentifier(AccessibilityID.programsList)
        .refreshable {
            await loadPrograms()
        }
        .task(id: employeeId) {
            await loadPrograms()
        }
    }

    @ViewBuilder
    private func programSection(title: String, list: [ProgramWithEdition]) -> some View {
        if !list.isEmpty {
            VStack(alignment: .leading, spacing: VCSpacing.space3) {
                SectionHeader(title: title)
                ForEach(list) { item in
                    Button {
                        router.push(.programDetail(editionId: item.edition.id), on: .programs)
                    } label: {
                        WellnessProgramCard(item: item, progress: progressByEdition[item.edition.id])
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func loadPrograms() async {
        isLoading = true
        errorMessage = nil
        do {
            let loaded = try await container.programRepository.fetchProgramsWithEditions(employeeId: employeeId)
            items = loaded.filter { $0.edition.status != .draft }
            var map: [String: IncentiveProgress] = [:]
            for item in items where item.incentive != nil {
                if let prog = try? await container.incentiveRepository.fetchIncentiveProgress(employeeId: employeeId, editionId: item.edition.id) {
                    map[item.edition.id] = prog
                }
            }
            progressByEdition = map
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}
