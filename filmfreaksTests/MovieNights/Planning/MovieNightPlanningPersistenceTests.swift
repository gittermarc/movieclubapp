import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPlanningPersistenceTests {
    @Test func legacyReadsDoNotWriteOrMigrateTheFile() async throws {
        let resources = DataSafetyResources(component: "planning-legacy-read")
        defer { try? resources.dispose() }
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let url = await local.fileURLForTesting()
        let original = CompletionTestData.snapshot([CompletionTestData.event()], version: 1)
        let encoded = try CompletionTestData.encode(original)
        let decodedSnapshot = try JSONSerialization.jsonObject(with: encoded) as? [String: Any]
        var json = try #require(decodedSnapshot)
        json.removeValue(forKey: "planningRecords")
        let bytes = try JSONSerialization.data(withJSONObject: json, options: [.sortedKeys])
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try bytes.write(to: url)
        let first = try await local.loadConfirmed()
        let second = try await local.loadConfirmed()
        #expect(first == second)
        #expect(first.planningRecords.isEmpty)
        #expect(first.eventsByGroup == original.eventsByGroup)
        let bytesAfterReads = try Data(contentsOf: url)
        #expect(bytesAfterReads == bytes)
    }

    @Test func confirmedChangesSurviveOldSnapshotsOmissionsRestartAndIdempotentRetry() async throws {
        let resources = DataSafetyResources(component: "planning-durable-order")
        defer { try? resources.dispose() }
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let event = CompletionTestData.event()
        var original = CompletionTestData.snapshot([event])
        let legacy = MovieNightResponse(eventId: event.id, userId: event.proposerUserId, userName: "Mitglied",
            decision: .accepted, respondedAt: event.createdAt.addingTimeInterval(0.125))
        original.responsesByGroup[event.groupId] = [legacy]
        try await local.commitSnapshot(original)
        let first = MovieNightEventChange(baseline: event, proposedStart: event.proposedStart.addingTimeInterval(86_400))
        let receipt1 = try await PlanningTestSupport.commit(.change(first), to: local, actor: event.proposerUserId)
        let moved = try #require(receipt1.record?.event)
        let second = MovieNightEventChange(baseline: moved, proposedStart: event.proposedStart, note: .set("Neu"))
        let receipt2 = try await PlanningTestSupport.commit(.change(second), to: local, actor: event.proposerUserId)
        let returned = try #require(receipt2.record?.event)
        try await local.commitSnapshot(original)
        try await local.commitSnapshot(CompletionTestData.snapshot([]))
        let restarted = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let loaded = try await restarted.loadConfirmed()
        #expect(loaded.eventsByGroup[event.groupId] == [returned])
        #expect(loaded.responsesByGroup[event.groupId] == [legacy])
        let restoredOperationIDs = loaded.planningRecords.map(\.id)
        #expect(restoredOperationIDs == [first.operationID, second.operationID])
        #expect(loaded.activityByGroup[event.groupId]?.count == 2)
        let returnedAnswer = MovieNightEffectiveResponses.project(event: returned, response: legacy)
        #expect(returnedAnswer.validity == .needsAnswer)
        let url = await restarted.fileURLForTesting()
        let before = try Data(contentsOf: url)
        let repeated = try await PlanningTestSupport.commit(.change(first), to: restarted, actor: event.proposerUserId)
        #expect(repeated.snapshot.eventsByGroup[event.groupId] == [returned])
        let bytesAfterRetry = try Data(contentsOf: url)
        #expect(bytesAfterRetry == before)
    }

    @Test func staleBaselineIsAConflictAndNoopHasNoWriteReceiptActivityOrRecoveryWork() async throws {
        let resources = DataSafetyResources(component: "planning-noop")
        defer { try? resources.dispose() }
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let event = CompletionTestData.event()
        try await local.commitSnapshot(CompletionTestData.snapshot([event]))
        let url = await local.fileURLForTesting()
        let bytes = try Data(contentsOf: url)
        let noop = MovieNightEventChange(baseline: event, proposedStart: event.proposedStart, note: .remove)
        let receipt = try await PlanningTestSupport.commit(.change(noop), to: local, actor: event.proposerUserId)
        #expect(receipt.record == nil)
        #expect(receipt.snapshot.planningRecords.isEmpty)
        let bytesAfterNoop = try Data(contentsOf: url)
        #expect(bytesAfterNoop == bytes)
        let first = MovieNightEventChange(baseline: event, note: .set("Erste Änderung"))
        _ = try await PlanningTestSupport.commit(.change(first), to: local, actor: event.proposerUserId)
        let acceptedBytes = try Data(contentsOf: url)
        let stale = MovieNightEventChange(baseline: event, note: .set("Veraltet"))
        await #expect(throws: MovieNightPlanningError.conflict) {
            _ = try await PlanningTestSupport.commit(.change(stale), to: local, actor: event.proposerUserId)
        }
        let bytesAfterConflict = try Data(contentsOf: url)
        #expect(bytesAfterConflict == acceptedBytes)
    }

    @Test func exactACKsCannotEraseANewerReceiptOrBeResurrectedByAnOldSnapshot() async throws {
        let resources = DataSafetyResources(component: "planning-ack-seeds")
        defer { try? resources.dispose() }
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let event = CompletionTestData.event()
        try await local.commitSnapshot(CompletionTestData.snapshot([event]))
        let first = MovieNightEventChange(baseline: event, note: .set("Eins"))
        let receipt1 = try await PlanningTestSupport.commit(.change(first), to: local, actor: event.proposerUserId)
        let second = MovieNightEventChange(baseline: try #require(receipt1.record?.event), note: .set("Zwei"))
        let receipt2 = try await PlanningTestSupport.commit(.change(second), to: local, actor: event.proposerUserId)
        try await local.acknowledgePlanning(operationIDs: [first.operationID, UUID()])
        try await local.commitSnapshot(receipt2.snapshot)
        let current = try await local.loadConfirmed()
        let currentPendingFlags = current.planningRecords.map(\.cloudPending)
        #expect(currentPendingFlags == [false, true])
        #expect(current.eventsByGroup == receipt2.snapshot.eventsByGroup)
    }
}
