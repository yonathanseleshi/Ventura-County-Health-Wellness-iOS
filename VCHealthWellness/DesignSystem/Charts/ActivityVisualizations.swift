import SwiftUI
import Charts

/// Circular functional progress indicator for daily steps.
/// Visually caps at 100% while displaying the employee's actual eligible step count and percentage.
public struct StepProgressRing: View {
    public let eligibleSteps: Int?
    public let dailyThreshold: Int
    public let progressPercent: Double
    public let goalAchieved: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        eligibleSteps: Int?,
        dailyThreshold: Int,
        progressPercent: Double,
        goalAchieved: Bool
    ) {
        self.eligibleSteps = eligibleSteps
        self.dailyThreshold = dailyThreshold
        self.progressPercent = progressPercent
        self.goalAchieved = goalAchieved
    }

    private var visualFraction: Double {
        min(1.0, max(0.0, progressPercent / 100.0))
    }

    private var accessibilityDescription: String {
        if let steps = eligibleSteps {
            let statusText = goalAchieved ? "daily goal achieved" : "in progress"
            return "Today's eligible steps, \(steps.formatted()) of \(dailyThreshold.formatted()), \(statusText)."
        }
        return "Today's eligible steps unavailable. Daily requirement is \(dailyThreshold.formatted()) steps."
    }

    public var body: some View {
        ZStack {
            Circle()
                .stroke(VCColors.ringTrack, lineWidth: 14)

            Circle()
                .trim(from: 0, to: visualFraction)
                .stroke(
                    goalAchieved ? VCColors.ringComplete : VCColors.ringFill,
                    style: StrokeStyle(lineWidth: 14, lineCap: .butt)
                )
                .rotationEffect(.degrees(-90))
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.45), value: visualFraction)

            VStack(spacing: 2) {
                Text(eligibleSteps.map { $0.formatted() } ?? "—")
                    .font(VCTypography.primaryMetric)
                    .foregroundStyle(VCColors.textDefault)
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
                Text("of \(dailyThreshold.formatted())")
                    .font(VCTypography.caption)
                    .foregroundStyle(VCColors.textMuted)
                Text("\(String(format: "%.1f", progressPercent))%")
                    .font(VCTypography.caption.weight(.bold))
                    .foregroundStyle(goalAchieved ? VCColors.forestGreen : VCColors.oceanBlue)
            }
            .padding(.horizontal, VCSpacing.space3)
        }
        .frame(width: 156, height: 156)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityDescription)
        .accessibilityIdentifier(AccessibilityID.dashboardStepCount)
    }
}

/// Primary Dashboard card displaying today's eligible steps, progress ring, validation state, and sync timestamp.
public struct DailyStepCard: View {
    public let summary: DailyActivitySummary?
    public let dailyThreshold: Int
    public let progressPercent: Double
    public let goalAchieved: Bool
    public let lastSyncLabel: String
    public let onViewActivity: () -> Void

    public init(
        summary: DailyActivitySummary?,
        dailyThreshold: Int,
        progressPercent: Double,
        goalAchieved: Bool,
        lastSyncLabel: String,
        onViewActivity: @escaping () -> Void
    ) {
        self.summary = summary
        self.dailyThreshold = dailyThreshold
        self.progressPercent = progressPercent
        self.goalAchieved = goalAchieved
        self.lastSyncLabel = lastSyncLabel
        self.onViewActivity = onViewActivity
    }

    public var body: some View {
        ContentCard(backgroundColor: VCColors.surface, borderColor: VCColors.oceanBlue200, accentBarColor: VCColors.oceanBlue) {
            VStack(alignment: .leading, spacing: VCSpacing.space4) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: VCSpacing.space1) {
                        Text("TODAY'S ELIGIBLE STEPS")
                            .font(VCTypography.sectionHeadline)
                            .foregroundStyle(VCColors.headingOnLight)
                        Text("Daily Requirement: \(dailyThreshold.formatted()) validated steps")
                            .font(VCTypography.caption)
                            .foregroundStyle(VCColors.textSecondary)
                    }
                    Spacer()
                    StatusLabel(
                        text: goalAchieved ? "Goal Achieved" : (summary?.coverageStatus == .missing ? "Missing Data" : "In Progress"),
                        systemImage: goalAchieved ? "checkmark.circle.fill" : "figure.walk",
                        tone: goalAchieved ? .secondary : .primary
                    )
                }

                HStack(spacing: VCSpacing.space4) {
                    StepProgressRing(
                        eligibleSteps: summary?.eligibleCount,
                        dailyThreshold: dailyThreshold,
                        progressPercent: progressPercent,
                        goalAchieved: goalAchieved
                    )

                    VStack(alignment: .leading, spacing: VCSpacing.space2) {
                        DailyGoalProgress(
                            eligibleSteps: summary?.eligibleCount,
                            dailyThreshold: dailyThreshold,
                            goalAchieved: goalAchieved
                        )
                        VCDivider()
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Validation: \(summary?.validationStatus.rawValue.replacingOccurrences(of: "_", with: " ").capitalized ?? "Unavailable")")
                                .font(VCTypography.caption)
                                .foregroundStyle(VCColors.textSecondary)
                            Text("Last Sync: \(lastSyncLabel)")
                                .font(VCTypography.caption)
                                .foregroundStyle(VCColors.textMuted)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                SecondaryButton(
                    title: "View Activity & History",
                    systemImage: "calendar",
                    accessibilityID: AccessibilityID.dashboardViewActivity,
                    action: onViewActivity
                )
            }
        }
    }
}

public struct DailyGoalProgress: View {
    public let eligibleSteps: Int?
    public let dailyThreshold: Int
    public let goalAchieved: Bool

    public var body: some View {
        VStack(alignment: .leading, spacing: VCSpacing.space1) {
            if let steps = eligibleSteps {
                if goalAchieved {
                    let extra = max(0, steps - dailyThreshold)
                    Text("Daily goal met")
                        .font(VCTypography.bodyEmphasis)
                        .foregroundStyle(VCColors.forestGreen)
                    Text("+\(extra.formatted()) steps above requirement")
                        .font(VCTypography.caption)
                        .foregroundStyle(VCColors.textSecondary)
                } else {
                    let remaining = max(0, dailyThreshold - steps)
                    Text("\(remaining.formatted()) steps remaining")
                        .font(VCTypography.bodyEmphasis)
                        .foregroundStyle(VCColors.textDefault)
                    Text("to reach today's qualifying threshold")
                        .font(VCTypography.caption)
                        .foregroundStyle(VCColors.textSecondary)
                }
            } else {
                Text("Activity unavailable")
                    .font(VCTypography.bodyEmphasis)
                    .foregroundStyle(VCColors.textDefault)
                Text("Sync Apple Health to check today's steps")
                    .font(VCTypography.caption)
                    .foregroundStyle(VCColors.textMuted)
            }
        }
    }
}

/// Seven-day step activity chart built with native Swift Charts and threshold reference rule.
public struct WeeklyActivityChart: View {
    public let records: [DailyActivitySummary]
    public let dailyThreshold: Int
    public let evaluationDate: DateOnly

    public init(records: [DailyActivitySummary], dailyThreshold: Int, evaluationDate: DateOnly) {
        self.records = records
        self.dailyThreshold = dailyThreshold
        self.evaluationDate = evaluationDate
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: VCSpacing.space2) {
            Chart {
                ForEach(records) { rec in
                    let state = ActivityIncentiveRules.determineActivityCoverageState(
                        rec,
                        threshold: dailyThreshold,
                        evaluationDate: evaluationDate
                    )
                    BarMark(
                        x: .value("Day", rec.activityDate.formattedWeekdayShort()),
                        y: .value("Eligible Steps", rec.eligibleCount ?? 0)
                    )
                    .foregroundStyle(barColor(for: state))
                    .cornerRadius(VCRadius.sm)
                    .annotation(position: .top) {
                        if state == .missing {
                            Text("?")
                                .font(.caption2.bold())
                                .foregroundStyle(VCColors.textMuted)
                        } else if state == .pendingValidation {
                            Text("P")
                                .font(.caption2.bold())
                                .foregroundStyle(VCColors.oceanBlue)
                        }
                    }
                }

                RuleMark(y: .value("Daily Requirement", dailyThreshold))
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
                    .foregroundStyle(VCColors.goalLine)
                    .annotation(position: .top, alignment: .trailing) {
                        Text("\(dailyThreshold.formatted()) goal")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(VCColors.forestGreen)
                    }
            }
            .chartYAxis {
                AxisMarks(position: .leading)
            }
            .frame(height: 180)
            .accessibilityLabel("Seven-day eligible step activity chart with \(dailyThreshold.formatted()) step daily goal line")

            HStack(spacing: VCSpacing.space3) {
                legendItem(color: VCColors.forestGreen, label: "Qualifying")
                legendItem(color: VCColors.oceanBlue200, label: "Below Goal")
                legendItem(color: VCColors.border, label: "? Missing · P Pending")
            }
            .font(VCTypography.caption)
        }
    }

    private func barColor(for state: ActivityCoverageDisplayState) -> Color {
        switch state {
        case .qualifying: return VCColors.forestGreen
        case .belowThreshold: return VCColors.oceanBlue200
        case .pendingValidation, .pendingSync: return VCColors.oceanBlue100
        case .missing, .confirmedZero, .rejected, .unresolved, .future: return VCColors.border
        }
    }

    private func legendItem(color: Color, label: String) -> some View {
        HStack(spacing: 4) {
            Rectangle()
                .fill(color)
                .frame(width: 10, height: 10)
            Text(label)
                .foregroundStyle(VCColors.textSecondary)
        }
    }
}

/// Monthly step bar chart built with Swift Charts.
public struct MonthlyActivityChart: View {
    public let records: [DailyActivitySummary]
    public let dailyThreshold: Int
    public let evaluationDate: DateOnly

    public var body: some View {
        Chart {
            ForEach(records) { rec in
                let state = ActivityIncentiveRules.determineActivityCoverageState(
                    rec,
                    threshold: dailyThreshold,
                    evaluationDate: evaluationDate
                )
                BarMark(
                    x: .value("Date", rec.activityDate.day),
                    y: .value("Steps", rec.eligibleCount ?? 0)
                )
                .foregroundStyle(state == .qualifying ? VCColors.forestGreen : VCColors.oceanBlue200)
            }
            RuleMark(y: .value("Threshold", dailyThreshold))
                .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
                .foregroundStyle(VCColors.goalLine)
        }
        .frame(height: 160)
        .accessibilityLabel("Monthly daily step chart with \(dailyThreshold.formatted()) step threshold")
    }
}

/// Accessible monthly activity calendar distinguishing all coverage/validation states
/// using both visual symbols/borders and spoken VoiceOver descriptions (never color alone).
public struct ActivityCalendar: View {
    public let year: Int
    public let month: Int
    public let recordsByDate: [DateOnly: DailyActivitySummary]
    public let dailyThreshold: Int
    public let evaluationDate: DateOnly
    public let programStart: DateOnly
    public let programEnd: DateOnly
    public let selectedDate: DateOnly
    public let onSelectDate: (DateOnly) -> Void

    private let weekdayHeaders = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)

    public init(
        year: Int,
        month: Int,
        recordsByDate: [DateOnly: DailyActivitySummary],
        dailyThreshold: Int,
        evaluationDate: DateOnly,
        programStart: DateOnly,
        programEnd: DateOnly,
        selectedDate: DateOnly,
        onSelectDate: @escaping (DateOnly) -> Void
    ) {
        self.year = year
        self.month = month
        self.recordsByDate = recordsByDate
        self.dailyThreshold = dailyThreshold
        self.evaluationDate = evaluationDate
        self.programStart = programStart
        self.programEnd = programEnd
        self.selectedDate = selectedDate
        self.onSelectDate = onSelectDate
    }

    private var monthDates: [DateOnly] {
        var dates: [DateOnly] = []
        for day in 1...31 {
            if let d = DateOnly(year: year, month: month, day: day) {
                dates.append(d)
            }
        }
        return dates
    }

    private var leadingBlanks: Int {
        guard let first = monthDates.first else { return 0 }
        return max(0, first.weekdayIndex - 1)
    }

    public var body: some View {
        VStack(spacing: VCSpacing.space2) {
            LazyVGrid(columns: columns, spacing: 4) {
                ForEach(weekdayHeaders, id: \.self) { label in
                    Text(label)
                        .font(VCTypography.caption.weight(.semibold))
                        .foregroundStyle(VCColors.textMuted)
                        .frame(maxWidth: .infinity)
                }

                ForEach(0..<leadingBlanks, id: \.self) { _ in
                    Color.clear.frame(height: 44)
                }

                ForEach(monthDates, id: \.self) { date in
                    let record = recordsByDate[date]
                    let state = ActivityIncentiveRules.determineActivityCoverageState(
                        record,
                        threshold: dailyThreshold,
                        evaluationDate: evaluationDate,
                        dateOverride: date
                    )
                    let isOutsideProgram = date < programStart || date > programEnd
                    ActivityCalendarDay(
                        date: date,
                        state: state,
                        eligibleSteps: record?.eligibleCount,
                        isSelected: date == selectedDate,
                        isOutsideProgram: isOutsideProgram,
                        onTap: { onSelectDate(date) }
                    )
                }
            }
            .accessibilityIdentifier(AccessibilityID.activityCalendar)
        }
    }
}

public struct ActivityCalendarDay: View {
    public let date: DateOnly
    public let state: ActivityCoverageDisplayState
    public let eligibleSteps: Int?
    public let isSelected: Bool
    public let isOutsideProgram: Bool
    public let onTap: () -> Void

    private var background: Color {
        if isOutsideProgram { return VCColors.surfaceSubtle }
        switch state {
        case .qualifying: return VCColors.forestGreen50
        case .belowThreshold: return VCColors.oceanBlue50
        case .pendingValidation, .pendingSync: return VCColors.sunYellow50
        case .missing, .confirmedZero, .rejected, .unresolved, .future: return VCColors.surface
        }
    }

    private var border: Color {
        if isSelected { return VCColors.oceanBlue }
        switch state {
        case .qualifying: return VCColors.forestGreen200
        case .belowThreshold: return VCColors.oceanBlue200
        case .pendingValidation, .pendingSync: return VCColors.sunYellow200
        case .missing, .confirmedZero, .rejected, .unresolved, .future: return VCColors.border
        }
    }

    private var badgeSymbol: String? {
        switch state {
        case .qualifying: return "checkmark.circle.fill"
        case .missing: return "questionmark.circle.fill"
        case .pendingValidation, .pendingSync: return "clock.fill"
        case .confirmedZero: return "minus.circle.fill"
        case .rejected: return "xmark.octagon.fill"
        case .unresolved: return "exclamationmark.circle.fill"
        case .belowThreshold: return "circle.lefthalf.filled"
        case .future: return nil
        }
    }

    private var spokenAccessibilityLabel: String {
        let dateText = date.formattedLong()
        switch state {
        case .qualifying:
            return "\(dateText). Qualifying day, \((eligibleSteps ?? 0).formatted()) eligible steps."
        case .belowThreshold:
            return "\(dateText). Below daily goal, \((eligibleSteps ?? 0).formatted()) eligible steps."
        case .missing:
            return "\(dateText). Activity data unavailable."
        case .confirmedZero:
            return "\(dateText). Confirmed zero steps."
        case .pendingValidation:
            return "\(dateText). Pending validation."
        case .pendingSync:
            return "\(dateText). Pending synchronization."
        case .rejected:
            return "\(dateText). Rejected activity."
        case .unresolved:
            return "\(dateText). Unresolved activity state."
        case .future:
            return "\(dateText). Future date."
        }
    }

    public var body: some View {
        Button(action: onTap) {
            VStack(spacing: 2) {
                Text("\(date.day)")
                    .font(VCTypography.caption.weight(isSelected ? .bold : .medium))
                    .foregroundStyle(state == .future || isOutsideProgram ? VCColors.textMuted : VCColors.textDefault)
                if let badgeSymbol, !isOutsideProgram {
                    Image(systemName: badgeSymbol)
                        .font(.system(size: 10))
                        .foregroundStyle(state == .qualifying ? VCColors.forestGreen : (state == .belowThreshold ? VCColors.oceanBlue : VCColors.textSecondary))
                        .accessibilityHidden(true)
                } else {
                    Spacer().frame(height: 10)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(background)
            .clipShape(RoundedRectangle(cornerRadius: VCRadius.sm, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: VCRadius.sm, style: .continuous)
                    .stroke(border, lineWidth: isSelected ? 2 : 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(spokenAccessibilityLabel)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

public struct ActivityHistoryRow: View {
    public let summary: DailyActivitySummary
    public let dailyThreshold: Int
    public let evaluationDate: DateOnly

    public var body: some View {
        let state = ActivityIncentiveRules.determineActivityCoverageState(
            summary,
            threshold: dailyThreshold,
            evaluationDate: evaluationDate
        )
        HStack(spacing: VCSpacing.space3) {
            Image(systemName: state.systemSymbolName)
                .foregroundStyle(state == .qualifying ? VCColors.forestGreen : (state == .belowThreshold ? VCColors.oceanBlue : VCColors.textSecondary))
                .frame(width: 24)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(summary.activityDate.formattedLong())
                    .font(VCTypography.bodyEmphasis)
                    .foregroundStyle(VCColors.textDefault)
                Text(summary.sourceSummary ?? state.label)
                    .font(VCTypography.caption)
                    .foregroundStyle(VCColors.textMuted)
                    .lineLimit(1)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(summary.eligibleCount.map { $0.formatted() } ?? "—")
                    .font(VCTypography.bodyEmphasis.monospacedDigit())
                    .foregroundStyle(VCColors.textDefault)
                Text(state.label)
                    .font(VCTypography.caption)
                    .foregroundStyle(state == .qualifying ? VCColors.forestGreen : VCColors.textMuted)
            }
        }
        .padding(.vertical, VCSpacing.space2)
        .accessibilityElement(children: .combine)
    }
}

public struct PersonalGoalCard: View {
    public let goal: PersonalGoal?
    public let progress: GoalProgress?
    public let onEditGoal: () -> Void

    public var body: some View {
        ContentCard(backgroundColor: VCColors.surface, borderColor: VCColors.border) {
            VStack(alignment: .leading, spacing: VCSpacing.space3) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("PERSONAL STEP GOAL")
                            .font(VCTypography.sectionHeadline)
                            .foregroundStyle(VCColors.headingOnLight)
                        Text("Optional personal target · Does not change County incentive rules")
                            .font(VCTypography.caption)
                            .foregroundStyle(VCColors.textMuted)
                    }
                    Spacer()
                    Button(goal == nil ? "Set Goal" : "Edit", action: onEditGoal)
                        .font(VCTypography.caption.weight(.semibold))
                        .foregroundStyle(VCColors.primary)
                        .frame(minHeight: 44)
                        .accessibilityIdentifier(AccessibilityID.activityEditGoalButton)
                }

                if let goal, let progress {
                    HStack {
                        Text("\(progress.actualCount.formatted()) / \(goal.targetCount.formatted()) steps")
                            .font(VCTypography.bodyEmphasis.monospacedDigit())
                            .foregroundStyle(VCColors.textDefault)
                        Spacer()
                        StatusLabel(
                            text: progress.achieved ? "Personal Goal Met" : "\(String(format: "%.0f", progress.percentComplete))%",
                            systemImage: progress.achieved ? "checkmark.circle.fill" : "flag.fill",
                            tone: progress.achieved ? .secondary : .primary
                        )
                    }

                    ProgressView(value: min(1.0, progress.percentComplete / 100.0))
                        .tint(progress.achieved ? VCColors.forestGreen : VCColors.oceanBlue)
                } else {
                    Text("No personal step goal configured. Set a personal daily or weekly target to track alongside your official County wellness progress.")
                        .font(VCTypography.supporting)
                        .foregroundStyle(VCColors.textSecondary)
                }
            }
        }
        .accessibilityIdentifier(AccessibilityID.activityPersonalGoalCard)
    }
}
