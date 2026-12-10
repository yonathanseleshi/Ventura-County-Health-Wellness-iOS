import XCTest
@testable import VCHealthWellness

@MainActor
final class HealthSyncAndCommunicationsTests: XCTestCase {
    func testMockHealthSyncAdvancesCheckpointAndRecordsSyncRun() async throws {
        let container = AppContainer(configuration: .demonstration)
        let coordinator = container.syncCoordinator

        let run = await coordinator.performSyncNow(employeeId: "EMP-009", mode: .manual)
        XCTAssertEqual(run?.status, .succeeded)
        XCTAssertNotNil(coordinator.localCheckpoint)

        let runs = try await container.healthSyncRepository.fetchSyncRuns(employeeId: "EMP-009")
        XCTAssertTrue(runs.contains(where: { $0.id == run?.id }))

        let openIssues = try await container.healthSyncRepository.fetchSyncIssues(employeeId: "EMP-009")
        XCTAssertTrue(openIssues.isEmpty)
    }

    func testOfflineSyncQueuesPendingBatchWithoutAdvancingCheckpoint() async {
        let container = AppContainer(configuration: .demonstration)
        let coordinator = container.syncCoordinator
        coordinator.isOfflineSimulationEnabled = true

        let run = await coordinator.performSyncNow(employeeId: "EMP-001", mode: .manual)
        XCTAssertNil(run)
        XCTAssertEqual(coordinator.pendingBatches.count, 1)
        XCTAssertNil(coordinator.localCheckpoint)
    }

    func testAnnouncementVisibilityBlocksDraftAndRestrictedAgencyAnnouncements() async throws {
        let container = AppContainer(configuration: .demonstration)

        // Maria Rivera (ORG-HCA) must NOT see draft ANN-004 or IT-only ANN-005
        let mariaVisible = try await container.announcementRepository.fetchVisibleAnnouncements(employeeId: "EMP-001")
        XCTAssertFalse(mariaVisible.contains(where: { $0.id == "ANN-004" }))
        XCTAssertFalse(mariaVisible.contains(where: { $0.id == "ANN-005" }))
        XCTAssertTrue(mariaVisible.contains(where: { $0.id == "ANN-001" }))

        // Direct detail access to restricted announcement must throw unauthorizedResource
        do {
            _ = try await container.announcementRepository.fetchAnnouncementDetail(announcementId: "ANN-005", employeeId: "EMP-001")
            XCTFail("Expected unauthorizedResource for restricted agency announcement.")
        } catch let error as AppError {
            XCTAssertEqual(error, .unauthorizedResource)
        }

        // Sarah Patel (ORG-ITS) CAN see ANN-005
        let sarahVisible = try await container.announcementRepository.fetchVisibleAnnouncements(employeeId: "EMP-003")
        XCTAssertTrue(sarahVisible.contains(where: { $0.id == "ANN-005" }))
    }

    func testNotificationReadStatesAndUnreadCountsUpdateConsistently() async throws {
        let container = AppContainer(configuration: .demonstration)
        let initialUnread = try await container.notificationRepository.unreadCount(userId: "USR-001")
        XCTAssertEqual(initialUnread, 3)

        try await container.notificationRepository.markAsRead(notificationId: "NOTIF-001", userId: "USR-001")
        let afterOne = try await container.notificationRepository.unreadCount(userId: "USR-001")
        XCTAssertEqual(afterOne, 2)

        try await container.notificationRepository.markAllAsRead(userId: "USR-001")
        let afterAll = try await container.notificationRepository.unreadCount(userId: "USR-001")
        XCTAssertEqual(afterAll, 0)
    }
}
