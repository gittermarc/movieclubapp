import CloudKit
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPlanningCloudWriterTests {
    @Test func aFreshFetchedChangeTagCannotAuthorizeAnAlreadyStaleBusinessBaseline() async throws {
        let event = CompletionTestData.event()
        let access = CompletionRecordFake()
        let writer = MovieNightEventCloudWriter(access: access)
        let id = CKRecord.ID(recordName: event.id.uuidString)
        try await writer.save(event, groupID: event.groupId, recordID: id, parent: nil)
        var remote = event
        remote.note = "Bereits vor dem Fetch geändert"
        remote.updatedAt = event.updatedAt.addingTimeInterval(-99_999)
        try await writer.save(remote, groupID: event.groupId, recordID: id, parent: nil)
        let change = MovieNightEventChange(baseline: event, proposedStart: event.proposedStart.addingTimeInterval(3_600))
        let receipt = try PlanningTestSupport.record(change)
        let target = try #require(receipt.event)
        let count = access.saveCount
        await #expect(throws: MovieNightPlanningError.conflict) {
            try await writer.savePlanning([receipt], finalEvent: target, creation: nil, recordID: id, parent: nil)
        }
        #expect(access.saveCount == count)
        #expect(access.stored?["note"] as? String == remote.note)
    }

    @Test func conditionalPatchPreservesUnknownCloudFieldsAndDetectsConcurrentCompletion() async throws {
        let event = CompletionTestData.event()
        let access = CompletionRecordFake()
        let writer = MovieNightEventCloudWriter(access: access)
        let id = CKRecord.ID(recordName: event.id.uuidString)
        try await writer.save(event, groupID: event.groupId, recordID: id, parent: nil)
        access.stored?["futureUnrelatedData"] = "exact bytes remain" as CKRecordValue
        let change = MovieNightEventChange(baseline: event, note: .set("Eine Notiz"))
        let receipt = try PlanningTestSupport.record(change)
        let target = try #require(receipt.event)
        try await writer.savePlanning([receipt], finalEvent: target, creation: nil, recordID: id, parent: nil)
        #expect(access.stored?["futureUnrelatedData"] as? String == "exact bytes remain")
        #expect(access.stored?["proposedStart"] as? Date == event.proposedStart)
        let repeatedCount = access.saveCount
        try await writer.savePlanning([receipt], finalEvent: target, creation: nil, recordID: id, parent: nil)
        #expect(access.saveCount == repeatedCount)
        let second = MovieNightEventChange(baseline: target, note: .remove)
        let secondReceipt = try PlanningTestSupport.record(second)
        let completed = try CompletionTestData.completed(target)
        access.beforeSave = {
            access.stored?[MovieNightCloudCompletionField.name] = completed.completionPayload?.cloudString as CKRecordValue?
            access.revision += 1
        }
        await #expect(throws: MovieNightCompletionError.recordVersionChanged) {
            try await writer.savePlanning([secondReceipt], finalEvent: try #require(secondReceipt.event),
                creation: nil, recordID: id, parent: nil)
        }
        await #expect(throws: MovieNightPlanningError.conflict) {
            try await writer.savePlanning([secondReceipt], finalEvent: try #require(secondReceipt.event),
                creation: nil, recordID: id, parent: nil)
        }
        #expect(access.stored?[MovieNightCloudCompletionField.name] as? String == completed.completionPayload?.cloudString)
    }

    @Test func newAndLegacyCloudFieldsDecodeWithoutConstructingACloudContainer() throws {
        var event = CompletionTestData.event()
        let term = try MovieNightTermIdentity(groupID: event.groupId, eventID: event.id, revisionID: UUID(), start: event.proposedStart)
        event.planningPayload = try MovieNightPlanningPayload(MovieNightPlanningState(term: term, operationID: UUID()))
        let answer = try PlanningTestSupport.bound(.accepted, event: event)
        let record = CKRecord(recordType: "MovieNightEvent", recordID: CKRecord.ID(recordName: event.id.uuidString))
        let writer = MovieNightEventCloudWriter(access: CompletionRecordFake())
        writer.applyOrdinaryFields(event, to: record)
        let copy = try MovieNightPlanningRecordCodec.event(record, groupID: event.groupId)
        #expect(copy.planningPayload == event.planningPayload)
        let copiedTerm = try copy.termIdentity()
        #expect(copiedTerm == term)
        let response = CKRecord(recordType: "MovieNightResponse")
        response[MovieNightCloudPlanningField.response] = answer.answerContextPayload?.cloudString as CKRecordValue?
        let decodedAnswerContext = MovieNightCloudPlanningField.decode(response, key: MovieNightCloudPlanningField.response)
        #expect(decodedAnswerContext == answer.answerContextPayload)
        response[MovieNightCloudPlanningField.response] = nil
        let decodedLegacyContext = MovieNightCloudPlanningField.decode(response, key: MovieNightCloudPlanningField.response)
        #expect(decodedLegacyContext == nil)
    }

    @Test func creationRequiresADurableOriginalCreateAndRetainsTheFullPatchChain() async throws {
        let event = CompletionTestData.event()
        let first = try PlanningTestSupport.record(MovieNightEventChange(baseline: event, note: .set("Eins")))
        let next = try #require(first.event)
        let second = try PlanningTestSupport.record(MovieNightEventChange(baseline: next, note: .set("Zwei")))
        let final = try #require(second.event)
        let access = CompletionRecordFake()
        let writer = MovieNightEventCloudWriter(access: access)
        let id = CKRecord.ID(recordName: event.id.uuidString)
        await #expect(throws: MovieNightPlanningError.conflict) {
            try await writer.savePlanning([first, second], finalEvent: final, creation: nil, recordID: id, parent: nil)
        }
        try await writer.savePlanning([first, second], finalEvent: final, creation: event, recordID: id, parent: nil)
        #expect(access.stored?["note"] as? String == "Zwei")
        #expect(access.saveCount == 1)
    }
}
