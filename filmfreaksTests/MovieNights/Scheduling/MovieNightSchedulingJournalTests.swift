import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightSchedulingJournalTests {
    @Test func nestedActivitiesAndSchedulingChainSurviveRestartAndAnOldACK() async throws {
        let resources = DataSafetyResources(component: "scheduling-journal")
        defer { try? resources.dispose() }
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let journal = MovieNightCloudDirtyJournal(rootURL: resources.rootURL)
        let event = CompletionTestData.event(status: .open)
        try await local.commitSnapshot(CompletionTestData.snapshot([event]))
        let establish = SchedulingTestSupport.command(event)
        let first = try await PlanningTestSupport.commit(.change(establish), to: local, actor: event.proposerUserId)
        let firstRecord = try #require(first.record)
        let firstEvent = try #require(firstRecord.event)
        let oldToken = UUID()
        _ = try journal.recordPlanningEvents([firstRecord], token: oldToken)
        let release = SchedulingTestSupport.command(firstEvent, action: .release(automaticStatus: .scheduled))
        let second = try await PlanningTestSupport.commit(.change(release), to: local, actor: event.proposerUserId)
        let secondRecord = try #require(second.record)
        let newToken = UUID()
        let entry = try journal.recordPlanningEvents([secondRecord], token: newToken)
        let restarted = MovieNightCloudDirtyJournal(rootURL: resources.rootURL)
        let restored = try restarted.entriesConfirmed(groupId: event.groupId)
        #expect(restored == [entry])
        #expect(entry.activity == nil)
        let nested = try #require(entry.planningRecords)
        let ids = nested.map(\.id)
        #expect(ids == [establish.operationID, release.operationID])
        let establishedActivity = try #require(nested[0].activity)
        let releaseActivity = try #require(nested[1].activity)
        #expect(establishedActivity.schedulingDetails?.action == .established)
        #expect(releaseActivity.schedulingDetails?.action == .released)
        #expect(establishedActivity.actorUserId == event.proposerUserId)
        #expect(releaseActivity.eventId == event.id)
        #expect(establishedActivity.editSummary()?.contains("Niemandem") == true)
        #expect(releaseActivity.editSummary()?.contains("einstimmigen") == true)
        try restarted.removeConfirmed(recordType: .event, recordId: event.id.uuidString,
            matchingToken: oldToken, groupId: event.groupId)
        let afterOldACK = try restarted.entriesConfirmed(groupId: event.groupId)
        #expect(afterOldACK == [entry])
        let repeated = try restarted.recordPlanningEvents([firstRecord, secondRecord], token: newToken)
        #expect(repeated.planningRecords == nested)
        #expect(repeated.event?.schedulingPayload == secondRecord.event?.schedulingPayload)
    }

    @Test func opaqueSchedulingPayloadCannotBeErasedByAnOrdinaryFieldlessSnapshot() async throws {
        let resources = DataSafetyResources(component: "scheduling-opaque-snapshot")
        defer { try? resources.dispose() }
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let raw = "{\"schemaVersion\":50,\"future\":{\"retain\":true}}"
        var event = CompletionTestData.event()
        event.schedulingPayload = .init(cloudString: raw)
        try await local.commitSnapshot(CompletionTestData.snapshot([event]))
        var oldProducer = event
        oldProducer.schedulingPayload = nil
        oldProducer.status = .open
        oldProducer.updatedAt = event.updatedAt.addingTimeInterval(100)
        try await local.commitSnapshot(CompletionTestData.snapshot([oldProducer]))
        let restarted = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let snapshot = try await restarted.loadConfirmed()
        let events = snapshot.eventsByGroup[event.groupId] ?? []
        let restored = try #require(events.first)
        #expect(restored.schedulingPayload?.cloudString == raw)
        #expect(restored.schedulingIssue != nil)
        let change = SchedulingTestSupport.command(restored)
        let url = await restarted.fileURLForTesting()
        let bytes = try Data(contentsOf: url)
        await #expect(throws: MovieNightPlanningError.unreadable) {
            _ = try await PlanningTestSupport.commit(.change(change), to: restarted, actor: event.proposerUserId)
        }
        let afterRejectedWrite = try Data(contentsOf: url)
        #expect(afterRejectedWrite == bytes)
    }
}
