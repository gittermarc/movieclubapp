import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPlanningResponsePrecisionTests {
    @Test(arguments: [Double(814_000_000).nextUp, Double(814_000_000).nextDown, 814_000_000.125])
    func fractionalResponseRetainsItsExactStoredValueAcrossSnapshotsRestartAndRetry(referenceSeconds: Double) async throws {
        let resources = DataSafetyResources(component: "planning-response-precision")
        defer { try? resources.dispose() }
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let event = CompletionTestData.event()
        let rawResponse = MovieNightResponse(eventId: event.id, userId: event.proposerUserId, userName: "Mitglied",
            decision: .accepted, respondedAt: Date(timeIntervalSinceReferenceDate: referenceSeconds))
        var original = CompletionTestData.snapshot([event])
        original.responsesByGroup[event.groupId] = [rawResponse]
        try await local.commitSnapshot(original)
        let firstRead = try await local.loadConfirmed()
        let persistedResponses = try #require(firstRead.responsesByGroup[event.groupId])
        let persistedResponse = try #require(persistedResponses.first)
        #expect(persistedResponses.count == 1)
        #expect(persistedResponse.eventId == rawResponse.eventId)
        #expect(persistedResponse.userId == rawResponse.userId)
        #expect(persistedResponse.userName == rawResponse.userName)
        #expect(persistedResponse.decision == rawResponse.decision)
        #expect(persistedResponse.answerContextPayload == nil)
        let inputMilliseconds = try MovieNightTermIdentity.milliseconds(rawResponse.respondedAt)
        let storedMilliseconds = try MovieNightTermIdentity.milliseconds(persistedResponse.respondedAt)
        #expect(storedMilliseconds == inputMilliseconds)

        let move = MovieNightEventChange(baseline: event, proposedStart: event.proposedStart.addingTimeInterval(3_600))
        let movedReceipt = try await PlanningTestSupport.commit(.change(move), to: local, actor: event.proposerUserId)
        let moved = try #require(movedReceipt.record?.event)
        let back = MovieNightEventChange(baseline: moved, proposedStart: event.proposedStart)
        _ = try await PlanningTestSupport.commit(.change(back), to: local, actor: event.proposerUserId)
        try await local.acknowledgePlanning(operationIDs: [move.operationID, back.operationID])
        try await local.commitSnapshot(original)
        try await local.commitSnapshot(CompletionTestData.snapshot([]))
        let restarted = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let loaded = try await restarted.loadConfirmed()
        #expect(loaded.responsesByGroup[event.groupId] == persistedResponses)
        let url = await restarted.fileURLForTesting()
        let beforeRetry = try Data(contentsOf: url)
        let repeated = try await PlanningTestSupport.commit(.change(move), to: restarted, actor: event.proposerUserId)
        #expect(repeated.snapshot.responsesByGroup[event.groupId] == persistedResponses)
        let afterRetry = try Data(contentsOf: url)
        #expect(afterRetry == beforeRetry)
    }
}
