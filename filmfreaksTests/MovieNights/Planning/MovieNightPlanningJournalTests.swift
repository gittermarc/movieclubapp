import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPlanningJournalTests {
    @Test func oldJournalResponsesRemainReadableAndNewBoundAnswersRetainTheirExactPayloadAndToken() throws {
        let resources = DataSafetyResources(component: "planning-journal-response")
        defer { try? resources.dispose() }
        let journal = MovieNightCloudDirtyJournal(rootURL: resources.rootURL)
        let event = CompletionTestData.event()
        let old = MovieNightResponse(eventId: event.id, userId: event.proposerUserId, userName: "Legacy", decision: .accepted)
        journal.recordResponseSave(old, groupId: event.groupId)
        let legacyEntries = try journal.entriesConfirmed(groupId: event.groupId)
        let oldEntry = try #require(legacyEntries.first)
        #expect(oldEntry.response?.answerContextPayload == nil)
        let command = try MovieNightAnswerChange(term: event.termIdentity(), userID: event.proposerUserId,
            userName: "Mitglied", decision: .declined, expectedResponse: old)
        let proposedResponse = try command.response(event: event, current: old, actorID: event.proposerUserId)
        let bound = try #require(proposedResponse)
        let receipt = MovieNightPlanningRecord(schemaVersion: 1, command: .answer(command), actorID: event.proposerUserId,
            activationID: UUID(), profileActivationID: UUID(), event: nil, response: bound, activity: nil, cloudPending: true)
        let token = UUID()
        let entry = try journal.recordPlanningResponse(receipt, token: token)
        let restored = MovieNightCloudDirtyJournal(rootURL: resources.rootURL)
        let restoredEntries = try restored.entriesConfirmed(groupId: event.groupId)
        #expect(restoredEntries == [entry])
        #expect(entry.response?.answerContextPayload == bound.answerContextPayload)
        try restored.removeConfirmed(recordType: .response, recordId: old.id, matchingToken: oldEntry.token, groupId: event.groupId)
        let entriesAfterOldACK = try restored.entriesConfirmed(groupId: event.groupId)
        #expect(entriesAfterOldACK.first?.token == token)
    }

    @Test func responseQueuesForEqualUUIDsInDifferentGroupsCannotReplaceEachOther() async throws {
        let resources = DataSafetyResources(component: "planning-response-groups")
        defer { try? resources.dispose() }
        let journal = MovieNightCloudDirtyJournal(rootURL: resources.rootURL)
        let transport = PlanningCloudTransport()
        var counts: [String: Int] = [:]
        let queue = MovieNightCloudSyncCoordinator(cloudStore: transport, beginSync: {}, endSync: {}, networkIsAvailable: { true },
            pendingCountDidChange: { counts[$1] = $0 }, batchDidSucceed: { _ in }, batchDidFail: { _, _ in },
            dirtyJournal: journal, routingIsReady: { _ in true }, automaticallySchedule: false)
        let event = CompletionTestData.event()
        let response = MovieNightResponse(eventId: event.id, userId: event.proposerUserId, userName: "Gleich", decision: .accepted)
        let acceptedGroupA = queue.queueResponseSave(response, groupId: "gruppe-a")
        #expect(acceptedGroupA)
        let acceptedGroupB = queue.queueResponseSave(response, groupId: "gruppe-b")
        #expect(acceptedGroupB)
        #expect(counts["gruppe-a"] == 1)
        #expect(counts["gruppe-b"] == 1)
        await queue.flushNow()
        #expect(transport.responses.count == 2)
        let groupAEntries = try journal.entriesConfirmed(groupId: "gruppe-a")
        #expect(groupAEntries.isEmpty)
        let groupBEntries = try journal.entriesConfirmed(groupId: "gruppe-b")
        #expect(groupBEntries.isEmpty)
    }

    @Test func explicitNullAndUnknownReceiptVersionsDoNotSilentlyBecomeEmptyLegacyJournals() throws {
        let resources = DataSafetyResources(component: "planning-journal-quarantine")
        defer { try? resources.dispose() }
        let journal = MovieNightCloudDirtyJournal(rootURL: resources.rootURL)
        let event = CompletionTestData.event()
        let change = MovieNightEventChange(baseline: event, note: .set("Schützen"))
        let receipt = try PlanningTestSupport.record(change)
        _ = try journal.recordPlanningEvents([receipt], token: UUID())
        let url = GroupScopedStorage.movieNightCloudDirtyJournalURL(root: resources.rootURL, groupId: event.groupId)
        let original = try Data(contentsOf: url)
        let decodedOriginalRows = try JSONSerialization.jsonObject(with: original) as? [[String: Any]]
        var values = try #require(decodedOriginalRows)
        values[0]["planningRecords"] = NSNull()
        let bytes = try JSONSerialization.data(withJSONObject: values)
        try bytes.write(to: url)
        #expect(throws: (any Error).self) { _ = try journal.entriesConfirmed(groupId: event.groupId) }
        #expect(throws: (any Error).self) { _ = try journal.recordPlanningEvents([receipt], token: UUID()) }
        let bytesAfterNullRejection = try Data(contentsOf: url)
        #expect(bytesAfterNullRejection == bytes)
        let decodedOriginalRowsAgain = try JSONSerialization.jsonObject(with: original) as? [[String: Any]]
        values = try #require(decodedOriginalRowsAgain)
        var records = try #require(values[0]["planningRecords"] as? [[String: Any]])
        records[0]["schemaVersion"] = 98
        values[0]["planningRecords"] = records
        let future = try JSONSerialization.data(withJSONObject: values)
        try future.write(to: url)
        #expect(throws: (any Error).self) { _ = try journal.entriesConfirmed(groupId: event.groupId) }
        #expect(throws: (any Error).self) { _ = try journal.recordPlanningEvents([receipt], token: UUID()) }
        let bytesAfterVersionRejection = try Data(contentsOf: url)
        #expect(bytesAfterVersionRejection == future)
    }
}
