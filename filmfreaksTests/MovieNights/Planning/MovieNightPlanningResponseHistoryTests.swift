import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPlanningResponseHistoryTests {
    @Test(arguments: [false, true], [false, true])
    func bothLegacyDecisionsSurviveMissingOrEmptyOldSnapshotsAndACKs(emptyGroup: Bool, acknowledged: Bool) async throws {
        let resources = DataSafetyResources(component: "planning-response-history-legacy")
        defer { try? resources.dispose() }
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let event = CompletionTestData.event()
        let accepted = MovieNightResponse(eventId: event.id, userId: event.proposerUserId, userName: "Dabei",
            decision: .accepted, respondedAt: event.createdAt)
        let declined = MovieNightResponse(eventId: event.id, userId: UUID(), userName: "Abgesagt",
            decision: .declined, respondedAt: event.createdAt.addingTimeInterval(1.25))
        let history = [accepted, declined]
        var original = CompletionTestData.snapshot([event])
        original.responsesByGroup[event.groupId] = history
        try await local.commitSnapshot(original)
        let move = MovieNightEventChange(baseline: event, proposedStart: event.proposedStart.addingTimeInterval(86_400))
        let movedReceipt = try await PlanningTestSupport.commit(.change(move), to: local, actor: event.proposerUserId)
        let moved = try #require(movedReceipt.record?.event)
        let back = MovieNightEventChange(baseline: moved, proposedStart: event.proposedStart)
        let returnedReceipt = try await PlanningTestSupport.commit(.change(back), to: local, actor: event.proposerUserId)
        let returned = try #require(returnedReceipt.record?.event)
        if acknowledged { try await local.acknowledgePlanning(operationIDs: [move.operationID, back.operationID]) }
        var older = original
        older.responsesByGroup[event.groupId] = emptyGroup ? [] : nil
        try await local.commitSnapshot(older)
        var omitted = CompletionTestData.snapshot([])
        omitted.responsesByGroup[event.groupId] = emptyGroup ? [] : nil
        try await local.commitSnapshot(omitted)
        let restarted = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let loaded = try await restarted.loadConfirmed()
        #expect(loaded.eventsByGroup[event.groupId] == [returned])
        #expect(loaded.responsesByGroup[event.groupId] == history)
        let operations = loaded.planningRecords.map(\.id)
        #expect(operations == [move.operationID, back.operationID])
        let pending = loaded.planningRecords.map(\.cloudPending)
        let expectedPending = [!acknowledged, !acknowledged]
        #expect(pending == expectedPending)
        let counts = MovieNightEffectiveResponses.counts(event: returned, responses: history,
            members: [accepted.userId, declined.userId])
        #expect(counts.accepted == 0)
        #expect(counts.declined == 0)
        #expect(counts.open == 2)
        let url = await restarted.fileURLForTesting()
        let bytes = try Data(contentsOf: url)
        let retry = try await PlanningTestSupport.commit(.change(move), to: restarted, actor: event.proposerUserId)
        #expect(retry.snapshot.responsesByGroup[event.groupId] == history)
        #expect(retry.snapshot.activityByGroup[event.groupId]?.count == 2)
        let bytesAfterRetry = try Data(contentsOf: url)
        #expect(bytesAfterRetry == bytes)
    }

    @Test func boundAndOpaqueAnswersAndAnExistingCompletionKeepTheirExactStoredValues() async throws {
        let resources = DataSafetyResources(component: "planning-response-history-payloads")
        defer { try? resources.dispose() }
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let event = CompletionTestData.event()
        let bound = try PlanningTestSupport.bound(.accepted, event: event)
        let raw = " {\"schemaVersion\":901,\"future\":[1,2,3],\"text\":\"exakt erhalten\"} "
        let opaque = MovieNightResponse(eventId: event.id, userId: UUID(), userName: "Zukünftiger Kontext",
            decision: .declined, respondedAt: event.createdAt, answerContextPayload: .init(cloudString: raw))
        let completed = try CompletionTestData.completed(CompletionTestData.event())
        var original = CompletionTestData.snapshot([event, completed])
        original.responsesByGroup[event.groupId] = [bound, opaque]
        try await local.commitSnapshot(original)
        let move = MovieNightEventChange(baseline: event, proposedStart: event.proposedStart.addingTimeInterval(3_600))
        let receipt = try await PlanningTestSupport.commit(.change(move), to: local, actor: event.proposerUserId)
        let moved = try #require(receipt.record?.event)
        try await local.commitSnapshot(.empty())
        let restarted = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let loaded = try await restarted.loadConfirmed()
        #expect(loaded.responsesByGroup[event.groupId] == [bound, opaque])
        let actualOpaque = loaded.responsesByGroup[event.groupId]?.first(where: { $0.id == opaque.id })
        #expect(actualOpaque?.answerContextPayload?.cloudString == raw)
        let actualCompletion = loaded.eventsByGroup[event.groupId]?.first(where: { $0.id == completed.id })
        #expect(actualCompletion == completed)
        let effectiveBound = MovieNightEffectiveResponses.project(event: moved, response: bound)
        let effectiveOpaque = MovieNightEffectiveResponses.project(event: moved, response: opaque)
        #expect(effectiveBound.validity == .needsAnswer)
        #expect(effectiveOpaque.validity == .needsAnswer)
    }

    @Test func snapshotKnowingEveryReceiptCanPersistAnActualResponseUpdateAndRemoval() async throws {
        let resources = DataSafetyResources(component: "planning-response-history-current")
        defer { try? resources.dispose() }
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let event = CompletionTestData.event()
        let legacy = MovieNightResponse(eventId: event.id, userId: event.proposerUserId, userName: "Alt",
            decision: .accepted, respondedAt: event.createdAt)
        var original = CompletionTestData.snapshot([event])
        original.responsesByGroup[event.groupId] = [legacy]
        try await local.commitSnapshot(original)
        let move = MovieNightEventChange(baseline: event, proposedStart: event.proposedStart.addingTimeInterval(3_600))
        let receipt = try await PlanningTestSupport.commit(.change(move), to: local, actor: event.proposerUserId)
        let moved = try #require(receipt.record?.event)
        let updated = try PlanningTestSupport.bound(.declined, event: moved)
        var current = receipt.snapshot
        current.responsesByGroup[event.groupId] = [updated]
        try await local.commitSnapshot(current)
        let refreshed = try await local.loadConfirmed()
        #expect(refreshed.responsesByGroup[event.groupId] == [updated])
        current.responsesByGroup[event.groupId] = []
        try await local.commitSnapshot(current)
        var omittedCurrent = current
        omittedCurrent.responsesByGroup.removeValue(forKey: event.groupId)
        try await local.commitSnapshot(omittedCurrent)
        let restarted = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let loaded = try await restarted.loadConfirmed()
        #expect(loaded.responsesByGroup[event.groupId] == nil)
        #expect(loaded.eventsByGroup[event.groupId] == [moved])
        #expect(loaded.planningRecords == refreshed.planningRecords)
    }
}
