import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPlanningResponseHistoryBoundaryTests {
    @Test func protectionUsesTheExactGroupAndEventAndDoesNotReplaceAnIncomingAnswer() async throws {
        let resources = DataSafetyResources(component: "planning-response-history-scope")
        defer { try? resources.dispose() }
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let event = CompletionTestData.event()
        let sibling = CompletionTestData.event()
        var foreign = event
        foreign.groupId = "other-history-club"
        let accepted = MovieNightResponse(eventId: event.id, userId: event.proposerUserId, userName: "Ursprünglich",
            decision: .accepted, respondedAt: event.createdAt)
        let declined = MovieNightResponse(eventId: event.id, userId: UUID(), userName: "Historische Absage",
            decision: .declined, respondedAt: event.createdAt)
        let siblingAnswer = MovieNightResponse(eventId: sibling.id, userId: accepted.userId, userName: "Anderer Abend",
            decision: .accepted, respondedAt: event.createdAt)
        var foreignAnswer = declined
        foreignAnswer.userName = "Gleiche UUIDs in anderer Gruppe"
        foreignAnswer.decision = .accepted
        var original = CompletionTestData.snapshot([event, sibling])
        original.eventsByGroup[foreign.groupId] = [foreign]
        original.responsesByGroup[event.groupId] = [accepted, declined, siblingAnswer]
        original.responsesByGroup[foreign.groupId] = [foreignAnswer]
        try await local.commitSnapshot(original)
        let move = MovieNightEventChange(baseline: event, proposedStart: event.proposedStart.addingTimeInterval(3_600))
        _ = try await PlanningTestSupport.commit(.change(move), to: local, actor: event.proposerUserId)
        var incomingAnswer = accepted
        incomingAnswer.userName = "Bereits im eingehenden Snapshot"
        incomingAnswer.decision = .declined
        var delayed = original
        delayed.responsesByGroup = [event.groupId: [incomingAnswer]]
        try await local.commitSnapshot(delayed)
        let restarted = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let loaded = try await restarted.loadConfirmed()
        #expect(loaded.responsesByGroup[event.groupId] == [incomingAnswer, declined])
        #expect(loaded.responsesByGroup[foreign.groupId] == nil)
        #expect(loaded.eventsByGroup[foreign.groupId] == [foreign])
        #expect(loaded.planningRecords.count == 1)
    }

    @Test func writeAndReadBackFailuresKeepHistoryRecoverableWithoutNewPlanningOperations() async throws {
        let resources = DataSafetyResources(component: "planning-response-history-faults")
        defer { try? resources.dispose() }
        let files = CompletionWorkflowFaultAccess()
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL, fileAccess: files.nightAccess)
        let event = CompletionTestData.event()
        let legacy = MovieNightResponse(eventId: event.id, userId: event.proposerUserId, userName: "Erhalten",
            decision: .declined, respondedAt: event.createdAt)
        var original = CompletionTestData.snapshot([event])
        original.responsesByGroup[event.groupId] = [legacy]
        try await local.commitSnapshot(original)
        let move = MovieNightEventChange(baseline: event, proposedStart: event.proposedStart.addingTimeInterval(3_600))
        let receipt = try await PlanningTestSupport.commit(.change(move), to: local, actor: event.proposerUserId)
        let moved = try #require(receipt.record?.event)
        let url = await local.fileURLForTesting()
        let bytes = try Data(contentsOf: url)
        files.failWrite("movieNights.json")
        await #expect(throws: CompletionWorkflowFaultAccess.Fault.write) {
            try await local.commitSnapshot(.empty())
        }
        let bytesAfterWriteFailure = try Data(contentsOf: url)
        #expect(bytesAfterWriteFailure == bytes)
        files.failWrite("movieNights.json", readBack: true)
        await #expect(throws: CompletionWorkflowFaultAccess.Fault.readBack) {
            try await local.commitSnapshot(.empty())
        }
        let restarted = MovieNightLocalPersistence(baseDirectory: resources.rootURL, fileAccess: files.nightAccess)
        let recoverable = try await restarted.loadConfirmed()
        #expect(recoverable.responsesByGroup[event.groupId] == [legacy])
        #expect(recoverable.eventsByGroup[event.groupId] == [moved])
        #expect(recoverable.planningRecords == receipt.snapshot.planningRecords)
        try await restarted.commitSnapshot(.empty())
        let retried = try await restarted.loadConfirmed()
        #expect(retried.responsesByGroup[event.groupId] == [legacy])
        #expect(retried.planningRecords == receipt.snapshot.planningRecords)
        #expect(retried.activityByGroup[event.groupId]?.count == 1)
    }
}
