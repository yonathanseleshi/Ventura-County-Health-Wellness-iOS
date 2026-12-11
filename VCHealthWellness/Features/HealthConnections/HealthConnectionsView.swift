import SwiftUI

/// Primary Health Connections overview screen.
/// Distinguishes observed Apple Health retrieval results from definitive read-permission claims,
/// queries availability from the active adapter, handles authorization errors explicitly,
/// and isolates Native HealthKit Diagnostic Mode from synthetic employee records.
public struct HealthConnectionsView: View {
    public let employeeId: String

    @Environment(AppContainer.self) private var container
    @Environment(AppRouter.self) private var router

    @State private var connection: HealthConnection? = nil
    @State private var capability: HealthCapabilitySnapshot? = nil
    @State private var coverage: SyncCoverage? = nil
    @State private var issues: [SyncIssue] = []
    @State private var authErrorMessage: String? = nil
    @State private var isLoading = true

    public init(employeeId: String) {
        self.employeeId = employeeId
    }

    private var activeSubjectId: String {
        container.syncCoordinator.resolvedSubjectId(for: employeeId)
    }

    private var pendingBatches: [LocalPendingActivityBatch] {
        container.syncCoordinator.pendingBatches(for: employeeId)
    }

    private var isOperationBusy: Bool {
        container.syncCoordinator.isSyncing || container.syncCoordinator.historicalProgress.isRunning
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: VCSpacing.space4) {
                PageHeader(
                    title: "Health Connections",
                    subtitle: container.isNativeHealthKitDevMode
                        ? "Native HealthKit Diagnostic Mode (Local-Only)"
                        : "Apple Health Integration (Demonstration Mode)"
                )

                if container.isNativeHealthKitDevMode {
                    FeedbackBanner(
                        title: "Isolated Native Diagnostic Mode",
                        message: "Active subject: \(activeSubjectId). Real Apple Health samples are inspected locally using the device clock and are NOT associated with synthetic employees, NOT uploaded to any backend, and NOT counted as official County activity.",
                        tone: .secondary,
                        systemImage: "heart.text.square.fill"
                    )
                }

                if let feedback = container.syncCoordinator.lastSyncFeedback {
                    FeedbackBanner(title: "Sync Status", message: feedback, tone: .secondary, systemImage: "checkmark.circle.fill")
                }
                if let error = authErrorMessage ?? container.syncCoordinator.lastSyncError {
                    FeedbackBanner(title: "Sync Notice", message: error, tone: .accent, systemImage: "exclamationmark.triangle.fill")
                }

                if isLoading {
                    LoadingStateView(message: "Loading health connection details...")
                } else {
                    ContentCard(backgroundColor: VCColors.surface, borderColor: VCColors.oceanBlue200) {
                        VStack(alignment: .leading, spacing: VCSpacing.space3) {
                            HStack {
                                HealthAvailabilityIndicator(isAvailable: container.syncCoordinator.isHealthDataAvailable)
                                Spacer()
                                if let connection {
                                    HealthConnectionStatusView(observedState: connection.observedAccessState)
                                } else {
                                    HealthConnectionStatusView(observedState: .setupRequired)
                                }
                            }

                            if let capability {
                                Text(capability.evidenceNote)
                                    .font(VCTypography.caption)
                                    .foregroundStyle(VCColors.textSecondary)
                            } else if connection == nil {
                                Text("No Apple Health connection is currently linked for this \(container.isNativeHealthKitDevMode ? "diagnostic session" : "account"). Tap Connect Apple Health below to begin read-only step setup.")
                                    .font(VCTypography.caption)
                                    .foregroundStyle(VCColors.textSecondary)
                            }

                            VCDivider()

                            if let connection {
                                LastSynchronizationDisplay(connection: connection)
                            }

                            if connection == nil || connection?.associationStatus == .setupRequired || connection?.provider == .none {
                                PrimaryButton(
                                    title: "Connect Apple Health",
                                    systemImage: "heart.text.square.fill",
                                    isDisabled: isOperationBusy,
                                    accessibilityID: AccessibilityID.healthConnect
                                ) {
                                    Task {
                                        authErrorMessage = nil
                                        do {
                                            _ = try await container.syncCoordinator.connectAppleHealth(employeeId: employeeId)
                                        } catch {
                                            authErrorMessage = "Unable to complete Apple Health authorization: \(error.localizedDescription). Review Health Setup Guidance if this persists."
                                        }
                                        await loadData()
                                    }
                                }
                            } else {
                                SyncNowButton(
                                    isSyncing: isOperationBusy,
                                    isSyntheticMode: container.syncCoordinator.isUsingSyntheticHealthKit
                                ) {
                                    Task {
                                        authErrorMessage = nil
                                        _ = await container.syncCoordinator.performSyncNow(employeeId: employeeId, mode: .manual)
                                        await loadData()
                                    }
                                }
                            }

                            if !pendingBatches.isEmpty {
                                SecondaryButton(
                                    title: "Retry \(pendingBatches.count) Pending Batch(es)",
                                    systemImage: "arrow.clockwise.circle.fill",
                                    isDisabled: isOperationBusy
                                ) {
                                    Task {
                                        _ = await container.syncCoordinator.retryPendingBatches(employeeId: employeeId)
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
                    } else if container.isNativeHealthKitDevMode {
                        SecondaryButton(
                            title: "Inspect Historical Apple Health Coverage",
                            systemImage: "clock.arrow.circlepath",
                            isDisabled: isOperationBusy,
                            accessibilityID: AccessibilityID.healthHistoricalSync
                        ) {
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

                    if !container.isNativeHealthKitDevMode {
                        ContentCard(backgroundColor: VCColors.surfaceSubtle, borderColor: VCColors.border) {
                            @Bindable var coordinator = container.demoSyncCoordinator
                            ToggleRow(
                                title: "Simulate Offline Sync Queue",
                                subtitle: "Demonstrates in-memory batch retention and idempotent retry when offline",
                                isOn: $coordinator.isOfflineSimulationEnabled
                            )
                        }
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
        .task(id: "\(employeeId)-\(container.isNativeHealthKitDevMode)") {
            await loadData()
        }
    }

    private func loadData() async {
        isLoading = true
        let subject = activeSubjectId
        connection = try? await container.activeHealthConnectionRepository.fetchHealthConnection(employeeId: subject)
        if let connId = connection?.id {
            capability = try? await container.activeHealthConnectionRepository.fetchCapabilitySnapshot(connectionId: connId)
            coverage = try? await container.activeHealthSyncRepository.fetchSyncCoverage(connectionId: connId)
        } else {
            capability = nil
            coverage = nil
        }
        issues = (try? await container.activeHealthSyncRepository.fetchSyncIssues(employeeId: subject)) ?? []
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
                    subtitle: container.isNativeHealthKitDevMode
                        ? "Local diagnostic inspection of up to 365 days of Apple Health step history"
                        : "Retrieve up to 365 days of available Apple Health step history"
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
                            Text("Retrieved: \(progress.retrievedSamples) · Ack: \(progress.acknowledgedSamples)")
                                .font(VCTypography.caption.monospacedDigit())
                        }

                        if progress.pendingProcessingSamples > 0 {
                            Text("Pending local retry: \(progress.pendingProcessingSamples) sample(s)")
                                .font(VCTypography.caption)
                                .foregroundStyle(VCColors.textSecondary)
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
                                title: progress.errorMessage != nil || progress.phase == .cancelled ? "Retry Historical Sync" : "Start 365-Day Historical Sync",
                                systemImage: "clock.arrow.circlepath",
                                isDisabled: container.syncCoordinator.isSyncing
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
                    message: "Requested range coverage is distinct from confirmed available activity coverage. Retrieving up to 365 days depends on records stored in Apple Health and user authorization. Calendar day boundaries use America/Los_Angeles (DST-safe).",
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

/// Displays synchronization runs from the active repository (demo or isolated diagnostic).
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
                PageHeader(
                    title: "Synchronization History",
                    subtitle: container.isNativeHealthKitDevMode
                        ? "Local-only diagnostic queries (isolated from demonstration history)"
                        : "Recent incremental, manual, and historical recovery runs"
                )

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
        .task(id: "\(employeeId)-\(container.isNativeHealthKitDevMode)") {
            let subject = container.syncCoordinator.resolvedSubjectId(for: employeeId)
            runs = (try? await container.activeHealthSyncRepository.fetchSyncRuns(employeeId: subject)) ?? []
            isLoading = false
        }
    }
}

/// Displays observed Apple Health activity sources from the active repository.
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
        .task(id: "\(employeeId)-\(container.isNativeHealthKitDevMode)") {
            let subject = container.syncCoordinator.resolvedSubjectId(for: employeeId)
            if let conn = try? await container.activeHealthConnectionRepository.fetchHealthConnection(employeeId: subject) {
                sources = (try? await container.activeHealthConnectionRepository.fetchActivitySources(connectionId: conn.id)) ?? []
            } else {
                sources = []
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
