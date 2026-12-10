import Foundation

public struct ProgramConfigurationValidationResult: Equatable, Sendable {
    public let isValid: Bool
    public let errors: [String]
    public let totalProgramDays: Int
}

public struct DistinctQualifyingDatesResult: Equatable, Sendable {
    public let count: Int
    public let qualifyingDates: [DateOnly]
    public let missingDates: [DateOnly]
}

/// Centralized, pure, independently testable domain calculation rules for
/// activity eligibility, distinct qualifying-day evaluation, incentive progress,
/// personal goals, manual-entry provenance, and announcement visibility.
///
/// NOTE: Prototype calculations mirror the refined Angular Web domain rules for
/// stakeholder demonstration consistency. In production, the shared backend
/// remains the sole authority for official activity totals and incentive qualification.
public enum ActivityIncentiveRules {

    // MARK: - Activity Eligibility & Provenance

    /// Classifies a HealthKit sample's recording provenance.
    /// Absent `wasUserEntered` metadata is classified as `.unknownProvenance` rather than
    /// assumed automatic, and explicit `true` is excluded as `.identifiableManualEntry`.
    public static func classifyProvenance(
        wasUserEntered: Bool?,
        isKnownAutomaticSource: Bool
    ) -> ActivityProvenanceClassification {
        if wasUserEntered == true {
            return .identifiableManualEntry
        }
        if wasUserEntered == false && isKnownAutomaticSource {
            return .automaticSupported
        }
        return .unknownProvenance
    }

    /// Evaluates whether a raw `ActivityRecord` is eligible under initial prototype rules.
    public static func evaluateRecordEligibility(_ record: ActivityRecord, evaluatedAt: Date) -> ActivityValidationResult {
        switch record.provenance {
        case .identifiableManualEntry:
            return ActivityValidationResult(
                id: "VAL-\(record.id)",
                recordId: record.id,
                disposition: .excludedManual,
                reasonCode: "MANUAL_ENTRY_EXCLUDED",
                evaluatedAt: evaluatedAt
            )
        case .unknownProvenance:
            return ActivityValidationResult(
                id: "VAL-\(record.id)",
                recordId: record.id,
                disposition: .reviewRequired,
                reasonCode: "UNKNOWN_PROVENANCE_PENDING_POLICY",
                evaluatedAt: evaluatedAt
            )
        case .automaticSupported:
            if record.stepCount < 0 {
                return ActivityValidationResult(
                    id: "VAL-\(record.id)",
                    recordId: record.id,
                    disposition: .rejected,
                    reasonCode: "NEGATIVE_STEP_COUNT",
                    evaluatedAt: evaluatedAt
                )
            }
            return ActivityValidationResult(
                id: "VAL-\(record.id)",
                recordId: record.id,
                disposition: .accepted,
                reasonCode: "AUTOMATIC_SOURCE_ACCEPTED",
                evaluatedAt: evaluatedAt
            )
        }
    }

    /// Determines whether a `DailyActivitySummary` is eligible for official threshold evaluation.
    /// Excludes future dates, missing coverage, pending sync, pending validation, rejected records,
    /// and `nil` eligible counts.
    public static func isDailyRecordEligibleForEvaluation(
        _ record: DailyActivitySummary?,
        evaluationDate: DateOnly
    ) -> Bool {
        guard let record else { return false }
        guard record.activityDate <= evaluationDate else { return false }
        guard record.coverageStatus != .missing && record.coverageStatus != .pendingSync && record.coverageStatus != .future else {
            return false
        }
        guard record.validationStatus == .validated else { return false }
        guard let eligible = record.eligibleCount, eligible >= 0 else { return false }
        return true
    }

    /// Evaluates whether a daily activity summary satisfies a positive daily eligible-step threshold.
    public static func satisfiesStepThreshold(
        _ record: DailyActivitySummary?,
        threshold: Int,
        evaluationDate: DateOnly
    ) -> Bool {
        guard threshold > 0 else { return false }
        guard isDailyRecordEligibleForEvaluation(record, evaluationDate: evaluationDate) else {
            return false
        }
        return (record?.eligibleCount ?? 0) >= threshold
    }

    /// Maps a daily activity summary into a single unambiguous display state.
    /// Never coerces `nil` or missing coverage into confirmed zero.
    public static func determineActivityCoverageState(
        _ record: DailyActivitySummary?,
        threshold: Int,
        evaluationDate: DateOnly,
        dateOverride: DateOnly? = nil
    ) -> ActivityCoverageDisplayState {
        let effectiveDate = dateOverride ?? record?.activityDate
        if let effectiveDate, effectiveDate > evaluationDate {
            return .future
        }
        guard let record else {
            return .missing
        }
        if record.coverageStatus == .missing {
            return .missing
        }
        if record.coverageStatus == .pendingSync {
            return .pendingSync
        }
        if record.validationStatus == .rejected {
            return .rejected
        }
        if record.validationStatus == .pendingValidation {
            return .pendingValidation
        }
        if record.coverageStatus == .confirmedZero || (record.validationStatus == .validated && record.eligibleCount == 0) {
            return .confirmedZero
        }
        if let eligible = record.eligibleCount, threshold > 0, eligible >= threshold, record.validationStatus == .validated {
            return .qualifying
        }
        return .belowThreshold
    }

    // MARK: - Deduplication & Distinct Qualifying Dates

    /// Deduplicates daily records by calendar date so duplicate records for the same date
    /// are never double-counted.
    ///
    /// Precedence favors authoritative validation state (`validated` > `pendingValidation` >
    /// `rejected` > `unresolved`/`missing`) and then the latest `calculatedAt` revision timestamp.
    /// Intentionally does NOT choose conflicting records solely because one has a higher step count.
    public static func deduplicateDailyActivitiesByDate(
        _ records: [DailyActivitySummary]
    ) -> [DateOnly: DailyActivitySummary] {
        func precedence(_ rec: DailyActivitySummary) -> Int {
            if rec.validationStatus == .validated && rec.coverageStatus != .missing && rec.eligibleCount != nil {
                return 4
            }
            if rec.validationStatus == .pendingValidation { return 3 }
            if rec.validationStatus == .rejected { return 2 }
            return 1
        }

        var byDate: [DateOnly: DailyActivitySummary] = [:]
        for record in records {
            guard let existing = byDate[record.activityDate] else {
                byDate[record.activityDate] = record
                continue
            }
            let existingScore = precedence(existing)
            let nextScore = precedence(record)
            if nextScore > existingScore {
                byDate[record.activityDate] = record
            } else if nextScore == existingScore && record.calculatedAt > existing.calculatedAt {
                byDate[record.activityDate] = record
            }
        }
        return byDate
    }

    /// Counts distinct qualifying calendar dates within `[startDate, min(endDate, evaluationDate)]`.
    public static func countDistinctQualifyingDates(
        records: [DailyActivitySummary],
        startDate: DateOnly,
        endDate: DateOnly,
        evaluationDate: DateOnly,
        threshold: Int
    ) -> DistinctQualifyingDatesResult {
        guard endDate >= startDate, threshold > 0 else {
            return DistinctQualifyingDatesResult(count: 0, qualifyingDates: [], missingDates: [])
        }
        let effectiveEnd = min(endDate, evaluationDate)
        guard effectiveEnd >= startDate else {
            return DistinctQualifyingDatesResult(count: 0, qualifyingDates: [], missingDates: [])
        }

        let byDate = deduplicateDailyActivitiesByDate(records)
        var qualifyingDates: [DateOnly] = []
        var missingDates: [DateOnly] = []

        for date in DateOnly.enumerateInclusive(from: startDate, to: effectiveEnd) {
            guard let rec = byDate[date] else {
                missingDates.append(date)
                continue
            }
            if rec.coverageStatus == .missing {
                missingDates.append(date)
            } else if satisfiesStepThreshold(rec, threshold: threshold, evaluationDate: evaluationDate) {
                qualifyingDates.append(date)
            }
        }

        return DistinctQualifyingDatesResult(
            count: qualifyingDates.count,
            qualifyingDates: qualifyingDates,
            missingDates: missingDates
        )
    }

    // MARK: - Period Summary

    public static func computeActivityPeriodSummary(
        employeeId: String,
        records: [DailyActivitySummary],
        startDate: DateOnly,
        endDate: DateOnly,
        evaluationDate: DateOnly,
        dailyThreshold: Int
    ) -> ActivityPeriodSummary {
        let byDate = deduplicateDailyActivitiesByDate(records)
        var totalEligibleSteps = 0
        var knownDays = 0
        var missingDays = 0
        var confirmedZeroDays = 0
        var pendingDays = 0
        var qualifyingDays = 0

        let effectiveEnd = min(endDate, evaluationDate)
        if effectiveEnd >= startDate {
            for date in DateOnly.enumerateInclusive(from: startDate, to: effectiveEnd) {
                guard let record = byDate[date] else {
                    missingDays += 1
                    continue
                }
                if record.coverageStatus == .missing {
                    missingDays += 1
                } else if record.validationStatus == .pendingValidation || record.coverageStatus == .pendingSync {
                    pendingDays += 1
                } else if record.validationStatus == .rejected {
                    continue
                } else if record.coverageStatus == .confirmedZero {
                    confirmedZeroDays += 1
                    knownDays += 1
                } else if record.validationStatus == .validated, let eligible = record.eligibleCount {
                    knownDays += 1
                    totalEligibleSteps += eligible
                    if dailyThreshold > 0 && eligible >= dailyThreshold {
                        qualifyingDays += 1
                    }
                }
            }
        }

        let average = knownDays > 0 ? Int((Double(totalEligibleSteps) / Double(knownDays)).rounded()) : 0
        return ActivityPeriodSummary(
            employeeId: employeeId,
            rangeStart: startDate,
            rangeEnd: endDate,
            totalEligibleSteps: totalEligibleSteps,
            knownDays: knownDays,
            missingDays: missingDays,
            confirmedZeroDays: confirmedZeroDays,
            pendingDays: pendingDays,
            qualifyingDays: qualifyingDays,
            averageStepsPerKnownDay: average
        )
    }

    // MARK: - Program Configuration Validation & Incentive Evaluation

    public static func validateProgramConfiguration(
        name: String,
        startDate: DateOnly,
        endDate: DateOnly,
        dailyThreshold: Int,
        requiredQualifyingDays: Int
    ) -> ProgramConfigurationValidationResult {
        var errors: [String] = []
        if name.trimmingCharacters(in: .whitespacesAndNewlines).count < 3 {
            errors.append("Program name must be at least 3 characters.")
        }
        let totalProgramDays: Int
        if endDate < startDate {
            errors.append("End date must be on or after start date.")
            totalProgramDays = 0
        } else {
            totalProgramDays = DateOnly.daysBetweenInclusive(startDate, endDate)
        }
        if dailyThreshold < 1 {
            errors.append("Daily eligible step threshold must be a positive whole number.")
        }
        if requiredQualifyingDays < 1 {
            errors.append("Required qualifying days must be a positive whole number.")
        }
        if totalProgramDays > 0 && requiredQualifyingDays > totalProgramDays {
            errors.append("Required qualifying days (\(requiredQualifyingDays)) cannot exceed total program days (\(totalProgramDays)).")
        }
        return ProgramConfigurationValidationResult(
            isValid: errors.isEmpty,
            errors: errors,
            totalProgramDays: totalProgramDays
        )
    }

    /// Evaluates official `IncentiveProgress` from normalized daily records and a configured
    /// `IncentiveRuleVersion`. Prevents division by zero, negative remaining days, and silent fallbacks.
    public static func evaluateIncentiveProgress(
        employeeId: String,
        edition: ProgramEdition?,
        incentive: IncentiveDefinition?,
        records: [DailyActivitySummary],
        evaluationDate: DateOnly,
        historicalQualification: IncentiveQualification? = nil
    ) -> IncentiveProgress {
        guard let edition, let incentive else {
            return IncentiveProgress(
                employeeId: employeeId,
                editionId: edition?.id ?? "INVALID",
                incentiveId: incentive?.id ?? "INVALID",
                ruleVersionNumber: 0,
                dailyThreshold: 0,
                qualifyingDays: 0,
                requiredDays: 0,
                remainingDays: 0,
                elapsedProgramDays: 0,
                programDaysRemaining: 0,
                missingDays: 0,
                progressPercent: 0,
                displayProgressPercent: 0,
                calculatedAt: evaluationDate,
                isValid: false,
                invalidReason: "Selected program edition or incentive rule definition was not found.",
                canReachFromFutureDaysAlone: false,
                illustrativePaceDays: 0
            )
        }

        let rule = incentive.ruleVersion
        let validation = validateProgramConfiguration(
            name: edition.name,
            startDate: edition.startDate,
            endDate: edition.endDate,
            dailyThreshold: rule.dailyThreshold,
            requiredQualifyingDays: rule.requiredQualifyingDays
        )

        guard validation.isValid else {
            return IncentiveProgress(
                employeeId: employeeId,
                editionId: edition.id,
                incentiveId: incentive.id,
                ruleVersionNumber: rule.version,
                dailyThreshold: rule.dailyThreshold,
                qualifyingDays: 0,
                requiredDays: max(0, rule.requiredQualifyingDays),
                remainingDays: max(0, rule.requiredQualifyingDays),
                elapsedProgramDays: 0,
                programDaysRemaining: 0,
                missingDays: 0,
                progressPercent: 0,
                displayProgressPercent: 0,
                calculatedAt: evaluationDate,
                isValid: false,
                invalidReason: validation.errors.joined(separator: " "),
                canReachFromFutureDaysAlone: false,
                illustrativePaceDays: 0
            )
        }

        let totalProgramDays = validation.totalProgramDays
        let requiredDays = rule.requiredQualifyingDays

        if edition.status == .closed, let historicalQualification {
            let qDays = max(0, historicalQualification.qualifyingDaysSnapshot)
            let pct = roundToTwoDecimals((Double(qDays) / Double(requiredDays)) * 100.0)
            return IncentiveProgress(
                employeeId: employeeId,
                editionId: edition.id,
                incentiveId: incentive.id,
                ruleVersionNumber: rule.version,
                dailyThreshold: rule.dailyThreshold,
                qualifyingDays: qDays,
                requiredDays: requiredDays,
                remainingDays: max(0, requiredDays - qDays),
                elapsedProgramDays: totalProgramDays,
                programDaysRemaining: 0,
                missingDays: 0,
                progressPercent: pct,
                displayProgressPercent: min(100.0, pct),
                calculatedAt: evaluationDate,
                isValid: true,
                invalidReason: nil,
                canReachFromFutureDaysAlone: qDays >= requiredDays,
                illustrativePaceDays: requiredDays
            )
        }

        let elapsedProgramDays: Int
        if evaluationDate < edition.startDate {
            elapsedProgramDays = 0
        } else if evaluationDate > edition.endDate {
            elapsedProgramDays = totalProgramDays
        } else {
            elapsedProgramDays = DateOnly.daysBetweenInclusive(edition.startDate, evaluationDate)
        }

        let programDaysRemaining = max(0, totalProgramDays - elapsedProgramDays)
        let distinctResult = countDistinctQualifyingDates(
            records: records,
            startDate: edition.startDate,
            endDate: edition.endDate,
            evaluationDate: evaluationDate,
            threshold: rule.dailyThreshold
        )

        let qualifyingDays = distinctResult.count
        let remainingDays = max(0, requiredDays - qualifyingDays)
        let progressPercent = roundToTwoDecimals((Double(qualifyingDays) / Double(requiredDays)) * 100.0)
        let pace = Int(((Double(elapsedProgramDays) / Double(totalProgramDays)) * Double(requiredDays)).rounded())

        return IncentiveProgress(
            employeeId: employeeId,
            editionId: edition.id,
            incentiveId: incentive.id,
            ruleVersionNumber: rule.version,
            dailyThreshold: rule.dailyThreshold,
            qualifyingDays: qualifyingDays,
            requiredDays: requiredDays,
            remainingDays: remainingDays,
            elapsedProgramDays: elapsedProgramDays,
            programDaysRemaining: programDaysRemaining,
            missingDays: distinctResult.missingDates.count,
            progressPercent: progressPercent,
            displayProgressPercent: min(100.0, progressPercent),
            calculatedAt: evaluationDate,
            isValid: true,
            invalidReason: nil,
            canReachFromFutureDaysAlone: remainingDays <= programDaysRemaining,
            illustrativePaceDays: pace
        )
    }

    // MARK: - Personal Goals (Independent of Official Program Criteria)

    public static func evaluatePersonalGoalProgress(
        goal: PersonalGoal,
        records: [DailyActivitySummary],
        evaluationDate: DateOnly
    ) -> GoalProgress {
        let byDate = deduplicateDailyActivitiesByDate(records)
        let periodStart: DateOnly
        let periodEnd: DateOnly = evaluationDate

        switch goal.periodType {
        case .daily:
            periodStart = evaluationDate
        case .weekly:
            periodStart = evaluationDate.addingDays(-6)
        }

        var actual = 0
        for date in DateOnly.enumerateInclusive(from: periodStart, to: periodEnd) {
            if let rec = byDate[date],
               isDailyRecordEligibleForEvaluation(rec, evaluationDate: evaluationDate),
               let count = rec.eligibleCount {
                actual += count
            }
        }

        let target = max(1, goal.targetCount)
        let pct = roundToTwoDecimals((Double(actual) / Double(target)) * 100.0)
        return GoalProgress(
            goalId: goal.id,
            periodStart: periodStart,
            periodEnd: periodEnd,
            actualCount: actual,
            targetCount: target,
            percentComplete: pct,
            achieved: actual >= target
        )
    }

    // MARK: - Announcement Visibility

    public static func isAnnouncementVisibleToEmployee(
        announcement: Announcement,
        agencyId: String?,
        enrolledEditionIds: Set<String>,
        evaluationTimestampIso: String
    ) -> Bool {
        guard announcement.status == .published else { return false }
        guard announcement.publishAt <= evaluationTimestampIso else { return false }
        if let expiresAt = announcement.expiresAt, expiresAt < evaluationTimestampIso {
            return false
        }
        switch announcement.audienceType {
        case .allEmployees:
            return true
        case .specificAgency:
            guard let agencyId, let targetAgency = announcement.audienceAgencyId else { return false }
            return agencyId == targetAgency
        case .programParticipants:
            if let editionId = announcement.editionId {
                return enrolledEditionIds.contains(editionId)
            }
            return !enrolledEditionIds.isEmpty
        }
    }

    private static func roundToTwoDecimals(_ value: Double) -> Double {
        (value * 100.0).rounded() / 100.0
    }
}
