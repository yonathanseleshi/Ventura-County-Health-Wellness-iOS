import XCTest
@testable import VCHealthWellness

final class ActivityIncentiveRulesTests: XCTestCase {
    private let simDate = DateOnly(year: 2027, month: 7, day: 15)!
    private let programStart = DateOnly(year: 2027, month: 1, day: 1)!
    private let programEnd = DateOnly(year: 2027, month: 9, day: 30)!

    // MARK: - Synthetic Fixture Invariants (Maria Rivera)

    func testMariaRiveraFixtureInvariants() {
        let snapshot = SyntheticDatasetFixture.create()
        guard let maria = snapshot.employees.first(where: { $0.id == "EMP-001" }) else {
            return XCTFail("Expected primary employee EMP-001")
        }
        XCTAssertEqual(maria.fullName, "Maria Rivera")
        XCTAssertEqual(maria.employeeNumber, "DEMO-001042")

        let records = snapshot.dailyActivitiesByEmployee["EMP-001"] ?? []
        let today = records.first { $0.activityDate == simDate }
        XCTAssertEqual(today?.eligibleCount, 6420)
        XCTAssertEqual(today?.validationStatus, .validated)

        let edition = snapshot.editions.first { $0.id == "ED-2027-STEP" }
        let incentive = snapshot.incentives.first { $0.id == "INC-2027-STEP" }
        let progress = ActivityIncentiveRules.evaluateIncentiveProgress(
            employeeId: "EMP-001",
            edition: edition,
            incentive: incentive,
            records: records,
            evaluationDate: simDate
        )

        XCTAssertTrue(progress.isValid)
        XCTAssertEqual(progress.qualifyingDays, 156)
        XCTAssertEqual(progress.requiredDays, 220)
        XCTAssertEqual(progress.remainingDays, 64)
        XCTAssertEqual(progress.progressPercent, 70.91, accuracy: 0.01)
        XCTAssertEqual(progress.programDaysRemaining, 77)
    }

    func testSpecialDemonstrationDatesMatchSpecification() {
        let snapshot = SyntheticDatasetFixture.create()
        let records = snapshot.dailyActivitiesByEmployee["EMP-001"] ?? []
        let byDate = Dictionary(uniqueKeysWithValues: records.map { ($0.activityDate.isoString, $0) })

        let july11 = byDate["2027-07-11"]
        XCTAssertEqual(july11?.coverageStatus, .missing)
        XCTAssertNil(july11?.eligibleCount)
        XCTAssertEqual(
            ActivityIncentiveRules.determineActivityCoverageState(july11, threshold: 5000, evaluationDate: simDate),
            .missing
        )

        let july3 = byDate["2027-07-03"]
        XCTAssertEqual(july3?.coverageStatus, .confirmedZero)
        XCTAssertEqual(july3?.eligibleCount, 0)
        XCTAssertEqual(
            ActivityIncentiveRules.determineActivityCoverageState(july3, threshold: 5000, evaluationDate: simDate),
            .confirmedZero
        )

        let july12 = byDate["2027-07-12"]
        XCTAssertEqual(july12?.validationStatus, .pendingValidation)
        XCTAssertNil(july12?.eligibleCount)
        XCTAssertEqual(
            ActivityIncentiveRules.determineActivityCoverageState(july12, threshold: 5000, evaluationDate: simDate),
            .pendingValidation
        )

        let june5 = byDate["2027-06-05"]
        XCTAssertEqual(june5?.recordedCount, 6250)
        XCTAssertEqual(june5?.eligibleCount, 4750)
        XCTAssertEqual(june5?.excludedManualCount, 1500)
        XCTAssertFalse(ActivityIncentiveRules.satisfiesStepThreshold(june5, threshold: 5000, evaluationDate: simDate))
    }

    // MARK: - Null / Negative Activity Values (Never Misclassified as Below Threshold)

    func testNilAndNegativeEligibleCountsNeverClassifiedAsBelowThresholdOrConfirmedZero() {
        let d1 = DateOnly(year: 2027, month: 5, day: 10)!
        let nilValidated = makeSummary(date: d1, eligible: nil, coverage: .reported, validation: .validated)
        XCTAssertEqual(
            ActivityIncentiveRules.determineActivityCoverageState(nilValidated, threshold: 5000, evaluationDate: simDate),
            .unresolved
        )

        let negativeValidated = makeSummary(date: d1, eligible: -250, coverage: .reported, validation: .validated)
        XCTAssertEqual(
            ActivityIncentiveRules.determineActivityCoverageState(negativeValidated, threshold: 5000, evaluationDate: simDate),
            .unresolved
        )
        XCTAssertFalse(ActivityIncentiveRules.satisfiesStepThreshold(negativeValidated, threshold: 5000, evaluationDate: simDate))

        let summary = ActivityIncentiveRules.computeActivityPeriodSummary(
            employeeId: "EMP-TEST",
            records: [negativeValidated],
            startDate: d1,
            endDate: d1,
            evaluationDate: simDate,
            dailyThreshold: 5000
        )
        XCTAssertEqual(summary.totalEligibleSteps, 0)
        XCTAssertEqual(summary.knownDays, 0)
        XCTAssertEqual(summary.qualifyingDays, 0)
    }

    func testPeriodSummaryEnumeratesMissingDatesConsistently() {
        let start = DateOnly(year: 2027, month: 7, day: 1)!
        let end = DateOnly(year: 2027, month: 7, day: 3)!
        let day1 = makeSummary(date: start, eligible: 6000)
        let day3 = makeSummary(date: end, eligible: 0, coverage: .confirmedZero, validation: .validated)

        let summary = ActivityIncentiveRules.computeActivityPeriodSummary(
            employeeId: "EMP-TEST",
            records: [day1, day3],
            startDate: start,
            endDate: end,
            evaluationDate: simDate,
            dailyThreshold: 5000
        )
        XCTAssertEqual(summary.qualifyingDays, 1)
        XCTAssertEqual(summary.confirmedZeroDays, 1)
        XCTAssertEqual(summary.knownDays, 2)
        XCTAssertEqual(summary.missingDays, 1)
        XCTAssertEqual(summary.missingDates, [DateOnly(year: 2027, month: 7, day: 2)!])
    }

    // MARK: - Conflicting Revisions & Distinct Qualifying Dates

    func testNewerAuthoritativeRejectionSupersedesOlderValidatedRecord() {
        let d1 = DateOnly(year: 2027, month: 4, day: 10)!
        let olderValidated = makeSummary(date: d1, eligible: 9000, validation: .validated, calculatedAt: "2027-04-10T10:00:00-07:00")
        let newerRejected = makeSummary(date: d1, eligible: nil, validation: .rejected, calculatedAt: "2027-04-11T08:00:00-07:00")

        let deduped = ActivityIncentiveRules.deduplicateDailyActivitiesByDate([olderValidated, newerRejected])
        XCTAssertEqual(deduped[d1]?.validationStatus, .rejected)
        XCTAssertNil(deduped[d1]?.eligibleCount)

        let result = ActivityIncentiveRules.countDistinctQualifyingDates(
            records: [olderValidated, newerRejected],
            startDate: programStart,
            endDate: programEnd,
            evaluationDate: simDate,
            threshold: 5000
        )
        XCTAssertEqual(result.count, 0)
    }

    func testEqualTimestampConflictingRevisionsBecomeUnresolved() {
        let d1 = DateOnly(year: 2027, month: 4, day: 12)!
        let revA = makeSummary(date: d1, eligible: 7000, validation: .validated, calculatedAt: "2027-04-12T10:00:00-07:00")
        let revB = makeSummary(date: d1, eligible: 3000, validation: .validated, calculatedAt: "2027-04-12T10:00:00-07:00")

        let deduped = ActivityIncentiveRules.deduplicateDailyActivitiesByDate([revA, revB])
        XCTAssertEqual(deduped[d1]?.validationStatus, .unresolved)
        XCTAssertNil(deduped[d1]?.eligibleCount)
        XCTAssertEqual(
            ActivityIncentiveRules.determineActivityCoverageState(deduped[d1], threshold: 5000, evaluationDate: simDate),
            .unresolved
        )
    }

    func testFutureRejectedPendingAndMissingRecordsExcludedFromQualification() {
        let future = makeSummary(date: DateOnly(year: 2027, month: 7, day: 20)!, eligible: 8000)
        let rejected = makeSummary(date: DateOnly(year: 2027, month: 7, day: 1)!, eligible: 8000, validation: .rejected)
        let pending = makeSummary(date: DateOnly(year: 2027, month: 7, day: 2)!, eligible: 8000, validation: .pendingValidation)
        let missing = makeSummary(date: DateOnly(year: 2027, month: 7, day: 4)!, eligible: nil, coverage: .missing, validation: .unresolved)
        let valid = makeSummary(date: DateOnly(year: 2027, month: 7, day: 5)!, eligible: 5000)

        let result = ActivityIncentiveRules.countDistinctQualifyingDates(
            records: [future, rejected, pending, missing, valid],
            startDate: programStart,
            endDate: programEnd,
            evaluationDate: simDate,
            threshold: 5000
        )
        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(result.qualifyingDates, [DateOnly(year: 2027, month: 7, day: 5)!])
    }

    // MARK: - Provenance & Manual Entry Exclusion

    func testManualEntryAndUnknownProvenanceHandling() {
        XCTAssertEqual(
            ActivityIncentiveRules.classifyProvenance(wasUserEntered: true, isKnownAutomaticSource: true),
            .identifiableManualEntry
        )
        XCTAssertEqual(
            ActivityIncentiveRules.classifyProvenance(wasUserEntered: nil, isKnownAutomaticSource: true),
            .unknownProvenance
        )
        XCTAssertEqual(
            ActivityIncentiveRules.classifyProvenance(wasUserEntered: false, isKnownAutomaticSource: false),
            .unknownProvenance
        )
        XCTAssertEqual(
            ActivityIncentiveRules.classifyProvenance(wasUserEntered: false, isKnownAutomaticSource: true),
            .automaticSupported
        )

        let unknownRecord = ActivityRecord(
            id: "REC-UNKNOWN",
            healthKitSampleUUID: "UUID-2",
            employeeId: "EMP-001",
            activityTypeCode: "steps",
            stepCount: 4000,
            startDate: Date(),
            endDate: Date(),
            sourceBundleIdentifier: "com.thirdparty.tracker",
            sourceDisplayName: "Third-Party Tracker",
            sourceVersion: nil,
            deviceModel: nil,
            wasUserEntered: nil,
            provenance: .unknownProvenance,
            retrievedAt: Date()
        )
        let evalUnknown = ActivityIncentiveRules.evaluateRecordEligibility(unknownRecord, evaluatedAt: Date())
        XCTAssertEqual(evalUnknown.disposition, .reviewRequired)
    }

    // MARK: - Invalid Program Configuration & Personal Goal Independence

    func testInvalidProgramConfigurationFailsSafelyWithoutNaN() {
        let invalidEdition = ProgramEdition(
            id: "ED-INVALID",
            programId: "P-1",
            name: "Bad",
            year: 2027,
            startDate: DateOnly(year: 2027, month: 9, day: 30)!,
            endDate: DateOnly(year: 2027, month: 1, day: 1)!,
            totalProgramDays: 0,
            timezone: "America/Los_Angeles",
            enrollmentMode: "automatic",
            eligibilitySummary: "All",
            status: .active
        )
        let badIncentive = IncentiveDefinition(
            id: "INC-BAD",
            editionId: "ED-INVALID",
            programId: "P-1",
            name: "Bad",
            description: "Bad",
            rewardSummary: "None",
            status: .active,
            ruleVersion: IncentiveRuleVersion(
                id: "R-BAD",
                incentiveId: "INC-BAD",
                version: 1,
                activityTypeCode: "steps",
                dailyThreshold: 0,
                requiredQualifyingDays: 0,
                effectiveFrom: programStart,
                approvalStatus: "draft",
                immutableAfterPublish: false
            )
        )
        let result = ActivityIncentiveRules.evaluateIncentiveProgress(
            employeeId: "EMP-001",
            edition: invalidEdition,
            incentive: badIncentive,
            records: [],
            evaluationDate: simDate
        )
        XCTAssertFalse(result.isValid)
        XCTAssertFalse(result.progressPercent.isNaN)
        XCTAssertNotNil(result.invalidReason)
    }

    func testPersonalGoalDoesNotAlterOfficialQualification() {
        let goal = PersonalGoal(
            id: "PG-TEST",
            userId: "USR-001",
            activityTypeCode: "steps",
            periodType: .daily,
            targetCount: 10_000,
            startDate: programStart,
            endDate: nil,
            status: .active,
            updatedAt: "2027-07-15T08:00:00-07:00"
        )
        let todayRec = makeSummary(date: simDate, eligible: 6420)
        let goalProgress = ActivityIncentiveRules.evaluatePersonalGoalProgress(
            goal: goal,
            records: [todayRec],
            evaluationDate: simDate
        )
        XCTAssertFalse(goalProgress.achieved)
        XCTAssertTrue(ActivityIncentiveRules.satisfiesStepThreshold(todayRec, threshold: 5000, evaluationDate: simDate))
    }

    // MARK: - Helpers

    private func makeSummary(
        date: DateOnly,
        eligible: Int?,
        coverage: ActivityCoverageStatus = .reported,
        validation: ActivityValidationStatus = .validated,
        calculatedAt: String = "2027-07-15T12:00:00-07:00"
    ) -> DailyActivitySummary {
        DailyActivitySummary(
            id: "DAS-TEST-\(date.isoString)-\(UUID().uuidString.prefix(4))",
            employeeId: "EMP-TEST",
            activityTypeCode: "steps",
            activityDate: date,
            timezone: "America/Los_Angeles",
            recordedCount: eligible,
            eligibleCount: eligible,
            excludedManualCount: 0,
            coverageStatus: coverage,
            validationStatus: validation,
            sourceSummary: "Apple Health",
            calculationVersion: "v1.0-test",
            calculatedAt: calculatedAt,
            lastSyncAt: calculatedAt
        )
    }
}
