import SwiftUI

/// Create or update an optional Personal Step Goal.
/// Personal goals are strictly independent of official County Wellness Incentive thresholds.
public struct PersonalGoalsView: View {
    public let employeeId: String
    public let userId: String

    @Environment(AppContainer.self) private var container
    @State private var periodType: PersonalGoal.PeriodType = .daily
    @State private var targetText: String = "7500"
    @State private var currentGoal: PersonalGoal? = nil
    @State private var progress: GoalProgress? = nil
    @State private var validationError: String? = nil
    @State private var saveConfirmation: String? = nil

    public init(employeeId: String, userId: String) {
        self.employeeId = employeeId
        self.userId = userId
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: VCSpacing.space4) {
                PageHeader(
                    title: "Personal Step Goals",
                    subtitle: "Optional personal motivation independent of official County incentive rules"
                )

                if let currentGoal, let progress {
                    PersonalGoalCard(goal: currentGoal, progress: progress, onEditGoal: {})
                }

                ContentCard {
                    VStack(alignment: .leading, spacing: VCSpacing.space3) {
                        Text("CONFIGURE PERSONAL TARGET")
                            .font(VCTypography.sectionHeadline)
                            .foregroundStyle(VCColors.headingOnLight)

                        Picker("Goal Period", selection: $periodType) {
                            Text("Daily").tag(PersonalGoal.PeriodType.daily)
                            Text("Weekly").tag(PersonalGoal.PeriodType.weekly)
                        }
                        .pickerStyle(.segmented)

                        LabeledTextField(
                            label: periodType == .daily ? "Daily Step Target" : "Weekly Step Target",
                            placeholder: periodType == .daily ? "e.g., 7500" : "e.g., 45000",
                            text: $targetText,
                            keyboardType: .numberPad,
                            helperText: "Must be between 500 and 100,000 steps. Does not change the official 5,000-step County incentive requirement."
                        )

                        if let validationError {
                            FormValidationMessage(validationError)
                        }
                        if let saveConfirmation {
                            FeedbackBanner(title: "Saved", message: saveConfirmation, tone: .secondary, systemImage: "checkmark.circle.fill")
                        }

                        PrimaryButton(title: "Save Personal Goal", systemImage: "checkmark.circle.fill") {
                            Task { await saveGoal() }
                        }
                    }
                }
            }
            .padding(VCSpacing.space4)
        }
        .background(VCColors.canvas)
        .navigationTitle("Personal Goals")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await loadGoal()
        }
    }

    private func loadGoal() async {
        if let existing = try? await container.personalGoalRepository.fetchActiveGoal(userId: userId) {
            currentGoal = existing
            periodType = existing.periodType
            targetText = "\(existing.targetCount)"
            let records = (try? await container.activityRepository.fetchAllDailyActivities(employeeId: employeeId)) ?? []
            progress = ActivityIncentiveRules.evaluatePersonalGoalProgress(
                goal: existing,
                records: records,
                evaluationDate: container.clock.today
            )
        }
    }

    private func saveGoal() async {
        validationError = nil
        saveConfirmation = nil
        guard let parsed = Int(targetText.trimmingCharacters(in: .whitespacesAndNewlines)) else {
            validationError = "Please enter a valid whole number of steps."
            return
        }
        do {
            let saved = try await container.personalGoalRepository.saveGoal(
                userId: userId,
                periodType: periodType,
                targetCount: parsed
            )
            currentGoal = saved
            let records = (try? await container.activityRepository.fetchAllDailyActivities(employeeId: employeeId)) ?? []
            progress = ActivityIncentiveRules.evaluatePersonalGoalProgress(
                goal: saved,
                records: records,
                evaluationDate: container.clock.today
            )
            saveConfirmation = "Personal \(periodType.rawValue) goal updated to \(parsed.formatted()) steps."
        } catch {
            validationError = error.localizedDescription
        }
    }
}
