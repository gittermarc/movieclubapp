import CloudKit
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightSchedulingCloudTests {
    @Test func explicitFactAndUnknownCloudFieldsSurviveCompletionAndLostACKRetry() async throws {
        let event = CompletionTestData.event(status: .open)
        let access = CompletionRecordFake()
        let writer = MovieNightEventCloudWriter(access: access)
        let id = CKRecord.ID(recordName: event.id.uuidString)
        try await writer.save(event, groupID: event.groupId, recordID: id, parent: nil)
        access.stored?["futureExtra"] = "unchanged bytes" as CKRecordValue
        let receipt = try PlanningTestSupport.record(MovieNightEventChange(baseline: event,
            scheduling: .establish, requestedAt: event.createdAt.addingTimeInterval(1)))
        let established = try #require(receipt.event)
        try await writer.savePlanning([receipt], finalEvent: established, creation: nil, recordID: id, parent: nil)
        let stored = try #require(access.stored)
        let decoded = try MovieNightPlanningRecordCodec.event(stored, groupID: event.groupId)
        #expect(decoded.schedulingPayload == established.schedulingPayload)
        #expect(decoded.explicitScheduling == established.explicitScheduling)
        let saves = access.saveCount
        try await writer.savePlanning([receipt], finalEvent: established, creation: nil, recordID: id, parent: nil)
        #expect(access.saveCount == saves)
        let completed = try CompletionTestData.completed(established)
        try await writer.save(completed, groupID: event.groupId, recordID: id, parent: nil)
        #expect(access.stored?[MovieNightCloudSchedulingField.name] as? String == established.schedulingPayload?.cloudString)
        #expect(access.stored?[MovieNightCloudCompletionField.name] as? String == completed.completionPayload?.cloudString)
        #expect(access.stored?["futureExtra"] as? String == "unchanged bytes")
    }

    @Test func staleReleaseCannotRemoveANewerFactEvenAfterFetchingItsChangeTag() async throws {
        let event = CompletionTestData.event(status: .open)
        let access = CompletionRecordFake()
        let writer = MovieNightEventCloudWriter(access: access)
        let id = CKRecord.ID(recordName: event.id.uuidString)
        try await writer.save(event, groupID: event.groupId, recordID: id, parent: nil)
        let first = try PlanningTestSupport.record(MovieNightEventChange(baseline: event, scheduling: .establish))
        let established = try #require(first.event)
        try await writer.savePlanning([first], finalEvent: established, creation: nil, recordID: id, parent: nil)
        let stale = try PlanningTestSupport.record(MovieNightEventChange(baseline: established,
            scheduling: .release(automaticStatus: .open)))
        let released = try #require(stale.event)
        try await writer.savePlanning([stale], finalEvent: released, creation: nil, recordID: id, parent: nil)
        let newer = try PlanningTestSupport.record(MovieNightEventChange(baseline: released, scheduling: .establish))
        let latest = try #require(newer.event)
        try await writer.savePlanning([newer], finalEvent: latest, creation: nil, recordID: id, parent: nil)
        let saves = access.saveCount
        await #expect(throws: MovieNightPlanningError.conflict) {
            try await writer.savePlanning([stale], finalEvent: released, creation: nil, recordID: id, parent: nil)
        }
        #expect(access.saveCount == saves)
        #expect(access.stored?[MovieNightCloudSchedulingField.name] as? String == latest.schedulingPayload?.cloudString)
    }

    @Test func ordinaryFieldlessSaveCannotEraseExistingSchedulingBaseline() async throws {
        let event = CompletionTestData.event(status: .open)
        let established = try MovieNightEventChange(baseline: event, scheduling: .establish)
            .apply(to: event, actorID: event.proposerUserId)
        let access = CompletionRecordFake()
        let writer = MovieNightEventCloudWriter(access: access)
        let id = CKRecord.ID(recordName: event.id.uuidString)
        try await writer.save(established, groupID: event.groupId, recordID: id, parent: nil)
        let saves = access.saveCount
        await #expect(throws: MovieNightPlanningError.conflict) {
            try await writer.save(event, groupID: event.groupId, recordID: id, parent: nil)
        }
        #expect(access.saveCount == saves)
        #expect(access.stored?[MovieNightCloudSchedulingField.name] as? String == established.schedulingPayload?.cloudString)
    }

    @Test func unknownSchedulingStringSurvivesCodecAndIndependentCompletionExactly() async throws {
        var event = CompletionTestData.event()
        let original = "\n{\"schemaVersion\":77,\"unknown\": [1, 2]}\n"
        event.schedulingPayload = MovieNightPlanningPayload(cloudString: original)
        let access = CompletionRecordFake()
        let writer = MovieNightEventCloudWriter(access: access)
        let id = CKRecord.ID(recordName: event.id.uuidString)
        try await writer.save(event, groupID: event.groupId, recordID: id, parent: nil)
        let stored = try #require(access.stored)
        let decoded = try MovieNightPlanningRecordCodec.event(stored, groupID: event.groupId)
        #expect(decoded.schedulingPayload?.cloudString == original)
        #expect(decoded.schedulingIssue != nil)
        let completed = try CompletionTestData.completed(decoded)
        try await writer.save(completed, groupID: event.groupId, recordID: id, parent: nil)
        #expect(access.stored?[MovieNightCloudSchedulingField.name] as? String == original)
        #expect(access.stored?[MovieNightCloudCompletionField.name] as? String == completed.completionPayload?.cloudString)
    }

    @Test func wrongCloudFieldTypeRemainsQuarantinedAndCannotBeWrittenAsAbsence() async throws {
        let event = CompletionTestData.event()
        let access = CompletionRecordFake()
        let writer = MovieNightEventCloudWriter(access: access)
        let id = CKRecord.ID(recordName: event.id.uuidString)
        try await writer.save(event, groupID: event.groupId, recordID: id, parent: nil)
        let wrong = Data([0, 1, 2, 255])
        access.stored?[MovieNightCloudSchedulingField.name] = wrong as CKRecordValue
        let stored = try #require(access.stored)
        let quarantined = try MovieNightPlanningRecordCodec.event(stored, groupID: event.groupId)
        #expect(quarantined.schedulingPayload != nil)
        #expect(quarantined.schedulingPayload?.cloudString == nil)
        let saves = access.saveCount
        await #expect(throws: MovieNightPlanningError.unreadable) {
            try await writer.save(quarantined, groupID: event.groupId, recordID: id, parent: nil)
        }
        #expect(access.saveCount == saves)
        #expect(access.stored?[MovieNightCloudSchedulingField.name] as? Data == wrong)
    }
}
