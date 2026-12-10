import SwiftUI

/// Activity tab: Activity Overview, Activity Calendar, Weekly & Monthly Swift Charts,
/// Daily Activity List, and Personal Goals (with NO manual step-entry controls).
public struct ActivityOverviewView: View {
    public let employeeId: String
    public let userId: String

    @Environment(AppContainer.self) private var container
    @Environment(AppRouter.self) private var router

    public enum ViewMode: String, CaseIterable, Identifiable {
        case calendar = "Calendar"
        case list = "Daily List"
        case charts = "Charts"
        public var id: String { rawValue }
    }

    @State private var viewMode: ViewMode = .calendar
    @State private var displayedYear: Int = 2027
    @State private var displayedMonth: Int = 7
    @State private var selectedDate: DateOnly = SyntheticDatasetFixture.simulatedDate
    @State private var records: [DailyActivitySummary] = []
    @State private var dailyThreshold: Int = 5000
    @State private var programStart: DateOnly = DateOnly(year: 2027, month: 1, day: 1)!
    @State private var programEnd: DateOnly = DateOnly(year: 2027, month: 9, day: 30)!
    @State private var personalGoal: PersonalGoal? = nil
    @State private var goalProgress: GoalProgress? = nil
    @State private var isLoading = true
    @State private var errorMessage: String? = nil

    public init(employeeId: String, userId: String) {
        self.employeeId = employeeId
        self.userId = userId
    }

    private var recordsByDate: [DateOnly: DailyActivitySummary] {
        ActivityIncentiveRules.deduplicateDailyActivitiesByDate(records)
    }

    private var monthRecords: [DailyActivitySummary] {
        records.filter { $0.activityDate.year == displayedYear && $0.activityDate.month == displayedMonth }
    }

    private var monthSummary: ActivityPeriodSummary {
        let start = DateOnly(year: displayedYear, month: displayedMonth, day: 1) ?? container.clock.today
        let lastDay = (1...31).compactMap { DateOnly(year: displayedYear, month: displayedMonth, day: $0) }.last ?? start
        return ActivityIncentiveRules.computeActivityPeriodSummary(
            employeeId: employeeId,
            records: records,
            startDate: start,
            endDate: lastDay,
            evaluationDate: container.clock.today,
            dailyThreshold: dailyThreshold
        )
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: VCSpacing.space4) {
                PageHeader(
                    title: "Activity & History",
                    subtitle: "Validated Apple Health steps · \(dailyThreshold.formatted())+ daily requirement"
                )

                Picker("Activity View", selection: $viewMode) {
                    ForEach(ViewMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)

                if isLoading {
                    LoadingStateView(message: "Loading activity records...")
                } else if let errorMessage {
                    ErrorStateView(message: errorMessage) {
                        Task { await loadActivity() }
                    }
                } else {
                    monthNavigator

                    HStack(spacing: VCSpacing.space3) {
                        MetricCard(title: "Qualifying Days", value: "\(monthSummary.qualifyingDays)", detail: "in month", tone: .secondary)
                        MetricCard(title: "Avg Steps / Known Day", value: monthSummary.averageStepsPerKnownDay.formatted(), detail: "\(monthSummary.knownDays) known", tone: .primary)
                        MetricCard(title: "Missing Days", value: "\(monthSummary.missingDays)", detail: "no sync data", tone: monthSummary.missingDays > 0 ? .accent : .neutral)
                    }

                    switch viewMode {
                    case .calendar:
                        calendarSection
                    case .list:
                        dailyListSection
                    case .charts:
                        chartsSection
                    }

                    PersonalGoalCard(goal: personalGoal, progress: goalProgress) {
                        router.push(.personalGoals, on: .activity)
                    }

                    FeedbackBanner(
                        title: "Official Activity Integrity",
                        message: "Official step counts are retrieved read-only from Apple Health and validated by the County platform. Manually entered steps are excluded from incentive qualification.",
                        tone: .neutral,
                        systemImage: "checkmark.shield.fill"
                    )
                }
            }
            .padding(VCSpacing.space4)
        }
        .background(VCColors.canvas)
        .navigationTitle("Activity")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    router.push(.healthConnections, on: .activity)
                } label: {
                    Image(systemName: "heart.text.square.fill")
                        .foregroundStyle(VCColors.oceanBlue)
                }
                .accessibilityLabel("Health Connections")
            }
        }
        .refreshable {
            await loadActivity()
        }
        .task(id: employeeId) {
            await loadActivity()
        }
    }

    private var monthNavigator: some View {
        let currentMonthDate = DateOnly(year: displayedYear, month: displayedMonth, day: 1) ?? container.clock.today
        return HStack {
            Button {
                shiftMonth(by: -1)
            } label: {
                Image(systemName: "chevron.left")
                    .frame(minWidth: 44, minHeight: 44)
            }
            .accessibilityLabel("Previous month")

            Spacer()
            Text(currentMonthDate.formattedMonthYear())
                .font(VCTypography.sectionHeadline)
                .foregroundStyle(VCColors.headingOnLight)
            Spacer()

            Button {
                shiftMonth(by: 1)
            } label: {
                Image(systemName: "chevron.right")
                    .frame(minWidth: 44, minHeight: 44)
            }
            .accessibilityLabel("Next month")
        }
        .padding(.horizontal, VCSpacing.space2)
        .background(VCColors.surface)
        .clipShape(RoundedRectangle(cornerRadius: VCRadius.md, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: VCRadius.md, style: .continuous)
                .stroke(VCColors.border, lineWidth: 1)
        )
        .accessibilityIdentifier(AccessibilityID.activityDateSelection)
    }

    private var calendarSection: some View {
        ContentCard {
            VStack(alignment: .leading, spacing: VCSpacing.space3) {
                ActivityCalendar(
                    year: displayedYear,
                    month: displayedMonth,
                    recordsByDate: recordsByDate,
                    dailyThreshold: dailyThreshold,
                    evaluationDate: container.clock.today,
                    programStart: programStart,
                    programEnd: programEnd,
                    selectedDate: selectedDate
                ) { tappedDate in
                    selectedDate = tappedDate
                }

                VCDivider()

                let selectedRecord = recordsByDate[selectedDate]
                let selectedState = ActivityIncentiveRules.determineActivityCoverageState(
                    selectedRecord,
                    threshold: dailyThreshold,
                    evaluationDate: container.clock.today,
                    dateOverride: selectedDate
                )
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(selectedDate.formattedLong())
                            .font(VCTypography.bodyEmphasis)
                        Text(
                            selectedRecord?.eligibleCount.map { "\($0.formatted()) eligible steps · \(selectedState.label)" }
                                ?? selectedState.label
                        )
                        .font(VCTypography.caption)
                        .foregroundStyle(VCColors.textSecondary)
                    }
                    Spacer()
                    Button("Inspect Day") {
                        router.push(.activityDetail(selectedDate), on: .activity)
                    }
                    .font(VCTypography.caption.weight(.semibold))
                    .foregroundStyle(VCColors.primary)
                    .frame(minHeight: 44)
                }
            }
        }
    }

    private var dailyListSection: some View {
        ContentCard {
            VStack(alignment: .leading, spacing: VCSpacing.space2) {
                if monthRecords.isEmpty {
                    Text("No activity records for this month.")
                        .font(VCTypography.supporting)
                        .foregroundStyle(VCColors.textSecondary)
                } else {
                    ForEach(monthRecords.sorted(by: { $0.activityDate > $1.activityDate })) { rec in
                        Button {
                            router.push(.activityDetail(rec.activityDate), on: .activity)
                        } label: {
                            ActivityHistoryRow(
                                summary: rec,
                                dailyThreshold: dailyThreshold,
                                evaluationDate: container.clock.today
                            )
                        }
                        .buttonStyle(.plain)
                        VCDivider()
                    }
                }
            }
        }
    }

    private var chartsSection: some View {
        VStack(spacing: VCSpacing.space4) {
            ContentCard {
                VStack(alignment: .leading, spacing: VCSpacing.space3) {
                    Text("MONTHLY STEP DISTRIBUTION")
                        .font(VCTypography.sectionHeadline)
                        .foregroundStyle(VCColors.headingOnLight)
                    if monthRecords.isEmpty {
                        Text("No daily records available in this month.")
                            .font(VCTypography.supporting)
                            .foregroundStyle(VCColors.textSecondary)
                    } else {
                        MonthlyActivityChart(
                            records: monthRecords,
                            dailyThreshold: dailyThreshold,
                            evaluationDate: container.clock.today
                        )
                    }
                }
            }

            ContentCard {
                VStack(alignment: .leading, spacing: VCSpacing.space3) {
                    Text("RECENT 7-DAY TREND")
                        .font(VCTypography.sectionHeadline)
                        .foregroundStyle(VCColors.headingOnLight)
                    let start7 = container.clock.today.addingDays(-6)
                    let recent7 = records.filter { $0.activityDate >= start7 && $0.activityDate <= container.clock.today }
                    WeeklyActivityChart(
                        records: recent7,
                        dailyThreshold: dailyThreshold,
                        evaluationDate: container.clock.today
                    )
                }
            }
        }
    }

    private func shiftMonth(by delta: Int) {
        var nextMonth = displayedMonth + delta
        var nextYear = displayedYear
        if nextMonth < 1 {
            nextMonth = 12
            nextYear -= 1
        } else if nextMonth > 12 {
            nextMonth = 1
            nextYear += 1
        }
        displayedMonth = nextMonth
        displayedYear = nextYear
    }

    private func loadActivity() async {
        isLoading = true
        errorMessage = nil
        do {
            if let active = try await container.programRepository.fetchActiveEditionAndIncentive(employeeId: employeeId) {
                dailyThreshold = active.incentive.ruleVersion.dailyThreshold
                programStart = active.edition.startDate
                programEnd = active.edition.endDate
            }
            records = try await container.activityRepository.fetchAllDailyActivities(employeeId: employeeId)
            personalGoal = try await container.personalGoalRepository.fetchActiveGoal(userId: userId)
            goalProgress = personalGoal.map {
                ActivityIncentiveRules.evaluatePersonalGoalProgress(goal: $0, records: records, evaluationDate: container.clock.today)
            }
            selectedDate = container.clock.today
            displayedYear = container.clock.today.year
            displayedMonth = container.clock.today.month
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}
