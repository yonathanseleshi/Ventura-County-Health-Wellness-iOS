import SwiftUI

/// Primary Health Connections overview screen.
/// Distinguishes observed Apple Health retrieval results from definitive read-permission claims
/// and clearly labels synthetic demonstration actions vs. isolated native HealthKit dev mode.
public struct HealthConnectionsView: View {
    public let employeeId: String

    @Environment(AppContainer.self) private var container
    @Environment(AppRouter.self) private var router

    @State private var connection: HealthConnection? = nil
    @State private var capability: HealthCapabilitySnapshot? = nil
    @State private var coverage: SyncCoverage? = nil
    @State private var issues: [SyncIssue] = []
    @State private var isLoading = true

    public init(employeeId: String) {
        self.employeeId = employeeId
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: VCSpacing.space4) {
                PageHeader(
                    title: "Health Connections",
                    subtitle: container.isNativeHealthKitDevMode
                        ? "Isolated Native Apple HealthKit Dev Mode"
                        : "Apple Health Integration (Demonstration Mode)"
                )

                if let feedback = container.syncCoordinator.lastSyncFeedback {
                    FeedbackBanner(title: "Sync Status", message: feedback, tone: .secondary, systemImage: "checkmark.circle.fill")
                }
                if let error = container.syncCoordinator.lastSyncError {
                    FeedbackBanner(title: "Sync Notice", message: error, tone: .accent, systemImage: "exclamationmark.triangle.fill")
                }

                if isLoading {
                    LoadingStateView(message: "Loading health connection details...")
                } else {
                    ContentCard(backgroundColor: VCColors.surface, borderColor: VCColors.oceanBlue200) {
                        VStack(alignment: .leading, spacing: VCSpacing.space3) {
                            HStack {
                                HealthAvailabilityIndicator(isAvailable: container.mockHealthKitService.isHealthDataAvailable())
                                Spacer()
                                if let connection {
                                    HealthConnectionStatusView(observedState: connection.observedAccessState)
                                }
                            }

                            if let capability {
                                Text(capability.evidenceNote)
                                    .font(VCTypography.caption)
                                    .foregroundStyle(VCColors.textSecondary)
                            }

                            VCDivider()

                            if let connection {
                                LastSynchronizationDisplay(connection: connection)
                            }

                            if connection?.associationStatus == .setupRequired || connection?.provider == .none {
                                PrimaryButton(
                                    title: "Connect Apple Health",
                                    systemImage: "heart.text.square.fill",
                                    accessibilityID: AccessibilityID.healthConnect
                                ) {
                                    Task {
                                        _ = try? await container.syncCoordinator.connectAppleHealth(employeeId: employeeId)
                                        await loadData()
                                    }
                                }
                            } else {
                                SyncNowButton(
                                    isSyncing: container.syncCoordinator.isSyncing,
                                    isSyntheticMode: container.syncCoordinator.isUsingSyntheticHealthKit
                                ) {
                                    Task {
                                        _ = await container.syncCoordinator.performSyncNow(employeeId: employeeId, mode: .manual)
                                        await loadData()
                                    }
                                }
                            }
                        }
                    }

                    if !issues.isEmpty {
                        ForEach(issues) { issue in
                            FeedbackBanner(
                                title: "Sync Issue: \(issue.category.replacingOccurrences(of: "_", with: " ").capitalized)",
                                message: "\(issue.sanitizedDetails) \(issue.recommendedAction)",
                                tone: .accent,
                                systemImage: "exclamationmark.triangle.fill"
                            )
                        }
                    }

                    if let coverage {
                        HistoricalCoverageCard(coverage: coverage) {
                            router.push(.historicalSync)
                        }
                    }

                    VStack(spacing: VCSpacing.space2) {
                        SecondaryButton(
                            title: "View Synchronization History",
                            systemImage: "clock.fill",
                            accessibilityID: AccessibilityID.healthSyncHistory
                        ) {
                            router.push(.syncHistory)
                        }

                        SecondaryButton(
                            title: "View Activity Sources",
                            systemImage: "applewatch",
                            accessibilityID: AccessibilityID.healthActivitySources
                        ) {
                            router.push(.activitySources)
                        }

                        SecondaryButton(
                            title: "Setup & Troubleshooting Guidance",
                            systemImage: "wrench.and.screwdriver.fill",
                            accessibilityID: AccessibilityID.healthTroubleshooting
                        ) {
                            router.push(.healthSetupGuidance)
                        }
                    }

                    ContentCard(backgroundColor: VCColors.surfaceSubtle, borderColor: VCColors.border) {
                        @Bindable var coordinator = container.syncCoordinator
                        ToggleRow(
                            title: "Simulate Offline Sync Queue",
                            subtitle: "Demonstrates local queuing when network connectivity is unavailable",
                            isOn: $coordinator.isOfflineSimulationEnabled
                        )
                    }
                }
            }
            .padding(VCSpacing.space4)
        }
        .background(VCColors.canvas)
        .navigationTitle("Health Connections")
        .navigationBarTitleDisplayMode(.inline)
        .refreshable {
            await loadData()
        }
        .task(id: employeeId) {
            await loadData()
        }
    }

    private func loadData() async {
        isLoading = true
        connection = try? await container.healthConnectionRepository.fetchHealthConnection(employeeId: employeeId)
        if let connId = connection?.id {
            capability = try? await container.healthConnectionRepository.fetchCapabilitySnapshot(connectionId: connId)
            coverage = try? await container.healthSyncRepository.fetchSyncCoverage(connectionId: connId)
        }
        issues = (try? await container.healthSyncRepository.fetchSyncIssues(employeeId: employeeId)) ?? []
        isLoading = false
    }
}

/// Bounded 365-day historical activity synchronization screen with progress, cancellation, and retry.
public struct HistoricalSyncView: View {
    public let employeeId: String
    @Environment(AppContainer.self) private var container

    public init(employeeId: String) {
        self.employeeId = employeeId
    }

    public var body: some View {
        let progress = container.syncCoordinator.historicalProgress
        ScrollView {
            VStack(alignment: .leading, spacing: VCSpacing.space4) {
                PageHeader(
                    title: "Historical Activity Sync",
                    subtitle: "Retrieve up to 365 days of available Apple Health step history"
                )

                ContentCard(backgroundColor: VCColors.oceanBlue50, borderColor: VCColors.oceanBlue200) {
                    VStack(alignment: .leading, spacing: VCSpacing.space3) {
                        Text("REQUESTED RANGE")
                            .font(VCTypography.caption.weight(.bold))
                            .foregroundStyle(VCColors.oceanBlue)
                        Text("\(progress.requestedStart.formattedLong()) – \(progress.requestedEnd.formattedLong())")
                            .font(VCTypography.bodyEmphasis)

                        ProgressView(value: progress.fractionCompleted)
                            .tint(VCColors.oceanBlue)

                        HStack {
                            Text("Windows: \(progress.completedChunks) / \(progress.totalChunks)")
                                .font(VCTypography.caption)
                            Spacer()
                            Text("Retrieved: \(progress.retrievedSamples) samples")
                                .font(VCTypography.caption.monospacedDigit())
                        }

                        if !progress.statusMessage.isEmpty {
                            Text(progress.statusMessage)
                                .font(VCTypography.supporting)
                                .foregroundStyle(VCColors.textSecondary)
                        }

                        if let err = progress.errorMessage {
                            FeedbackBanner(title: "Retrieval Error", message: err, tone: .accent, systemImage: "exclamationmark.triangle.fill")
                        }

                        if progress.isRunning {
                            SecondaryButton(title: "Cancel Retrieval", systemImage: "xmark.circle.fill") {
                                container.syncCoordinator.cancelHistoricalRecovery()
                            }
                        } else {
                            PrimaryButton(
                                title: progress.errorMessage != nil ? "Retry Historical Sync" : "Start 365-Day Historical Sync",
                                systemImage: "clock.arrow.circlepath"
                            ) {
                                Task {
                                    await container.syncCoordinator.runHistoricalRecovery(employeeId: employeeId, lookbackDays: 365)
                                }
                            }
                        }
                    }
                }

                FeedbackBanner(
                    title: "Historical Data Availability Notice",
                    message: "Retrieving up to 365 days depends on records stored in Apple Health and user authorization. Calendar day boundaries use America/Los_Angeles (DST-safe).",
                    tone: .neutral,
                    systemImage: "info.circle.fill"
                )
            }
            .padding(VCSpacing.space4)
        }
        .background(VCColors.canvas)
        .navigationTitle("Historical Sync")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Displays representative historical synchronization runs and recovery status.
public struct SyncHistoryView: View {
    public let employeeId: String
    @Environment(AppContainer.self) private var container
    @State private var runs: [SyncRun] = []
    @State private var isLoading = true

    public init(employeeId: String) {
        self.employeeId = employeeId
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: VCSpacing.space4) {
                PageHeader(title: "Synchronization History", subtitle: "Recent incremental, manual, and historical recovery runs")

                if isLoading {
                    LoadingStateView(message: "Loading sync history...")
                } else if runs.isEmpty {
                    EmptyStateView(
                        title: "No Synchronization History",
                        message: "Connect Apple Health and run Sync Now to see synchronization operations here.",
                        systemImage: "clock.fill"
                    )
                } else {
                    ContentCard {
                        VStack(alignment: .leading, spacing: VCSpacing.space2) {
                            ForEach(runs) { run in
                                SynchronizationHistoryRow(run: run)
                                VCDivider()
                            }
                        }
                    }
                }
            }
            .padding(VCSpacing.space4)
        }
        .background(VCColors.canvas)
        .navigationTitle("Sync History")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            runs = (try? await container.healthSyncRepository.fetchSyncRuns(employeeId: employeeId)) ?? []
            isLoading = false
        }
    }
}

/// Displays observed Apple Health activity sources and distinguishes reported source metadata
/// from final County source-eligibility policy.
public struct ActivitySourcesView: View {
    public let employeeId: String
    @Environment(AppContainer.self) private var container
    @State private var sources: [ActivitySource] = []
    @State private var isLoading = true

    public init(employeeId: String) {
        self.employeeId = employeeId
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: VCSpacing.space4) {
                PageHeader(title: "Activity Sources", subtitle: "Sources reported through Apple Health")

                FeedbackBanner(
                    title: "Source Policy & Provenance",
                    message: "Apple Health reports originating application metadata for each step sample. Final source eligibility and multi-device overlap reconciliation are governed by County backend policy.",
                    tone: .neutral,
                    systemImage: "info.circle.fill"
                )

                if isLoading {
                    LoadingStateView(message: "Loading activity sources...")
                } else if sources.isEmpty {
                    EmptyStateView(
                        title: "No Observed Activity Sources",
                        message: "No sources have reported step records yet. Connect Apple Health and sync to inspect sources.",
                        systemImage: "applewatch"
                    )
                } else {
                    ContentCard {
                        VStack(alignment: .leading, spacing: VCSpacing.space2) {
                            ForEach(sources) { source in
                                ActivitySourceRow(source: source)
                                VCDivider()
                            }
                        }
                    }
                }
            }
            .padding(VCSpacing.space4)
        }
        .background(VCColors.canvas)
        .navigationTitle("Activity Sources")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            if let conn = try? await container.healthConnectionRepository.fetchHealthConnection(employeeId: employeeId) {
                sources = (try? await container.healthConnectionRepository.fetchActivitySources(connectionId: conn.id)) ?? []
            }
            isLoading = false
        }
    }
}

/// Comprehensive setup & troubleshooting guidance for Apple Health, Apple Watch, wearables, and device changes.
public struct HealthSetupGuidanceView: View {
    public init() {}

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: VCSpacing.space4) {
                PageHeader(title: "Health Setup & Troubleshooting", subtitle: "Apple Health, Apple Watch, and wearable guidance")

                HealthSetupGuidanceCard(
                    title: "Managing Apple Health Access",
                    steps: [
                        "Open the Apple Health app on your iPhone.",
                        "Tap your profile icon in the top-right corner, then choose Apps > Ventura County Health & Wellness.",
                        "Confirm that Allow to Read > Steps is enabled.",
                        "Return to this app and tap Sync Now in Health Connections."
                    ]
                )

                HealthSetupGuidanceCard(
                    title: "Apple Watch & iPhone Motion",
                    steps: [
                        "Ensure your Apple Watch is paired and syncing with your iPhone.",
                        "Verify Motion & Fitness tracking is enabled in iOS Settings > Privacy & Security > Motion & Fitness.",
                        "Apple Health automatically reconciles overlapping iPhone and Apple Watch step intervals on-device; County backend validation performs official reconciliation."
                    ]
                )

                HealthSetupGuidanceCard(
                    title: "Compatible Wearable Companion Apps",
                    steps: [
                        "Open your wearable's companion app (e.g., Garmin Connect or other compatible companion apps subject to County validation).",
                        "Enable Apple Health integration inside the companion app so it writes Steps to Apple Health.",
                        "Note: Device-specific instructions are provisional placeholders pending County validation of supported third-party wearables."
                    ],
                    isPlaceholder: true
                )

                HealthSetupGuidanceCard(
                    title: "Changing Phones or Reinstalling",
                    steps: [
                        "Ensure Apple Health iCloud sync or encrypted backup restored your step history onto the new iPhone.",
                        "Sign in to Ventura County Health & Wellness and authorize read-only Steps access.",
                        "Run Retrieve Historical Activity in Health Connections to recover up to 365 days of available records."
                    ]
                )
            }
            .padding(VCSpacing.space4)
        }
        .background(VCColors.canvas)
        .navigationTitle("Setup Guidance")
        .navigationBarTitleDisplayMode(.inline)
    }
}
