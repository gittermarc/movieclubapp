import CloudKit
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightCompletionCloudTests {
    @Test func optionalFieldPreservesServerFactAndSameCompletionIsIdempotent() async throws {
        let event = CompletionTestData.event()
        let completed = try CompletionTestData.completed(event)
        let access = CompletionRecordFake()
        let writer = MovieNightEventCloudWriter(access: access)
        let id = CKRecord.ID(recordName: event.id.uuidString)
        try await writer.save(completed, groupID: event.groupId, recordID: id, parent: nil)
        let firstPayload = access.stored?[MovieNightCloudCompletionField.name] as? String
        var oldClient = event
        oldClient.status = .open
        oldClient.note = "Normales Update ohne Abschlussfeld"
        try await writer.save(oldClient, groupID: event.groupId, recordID: id, parent: nil)
        #expect(access.stored?[MovieNightCloudCompletionField.name] as? String == firstPayload)
        #expect(access.stored?["status"] as? String == "open")
        try await writer.save(completed, groupID: event.groupId, recordID: id, parent: nil)
        #expect(access.stored?[MovieNightCloudCompletionField.name] as? String == firstPayload)
        #expect(access.fetchCount == 3)
        #expect(access.saveCount == 3)
        #expect(MovieNightCloudCompletionField.name == "completionPayload")
    }

    @Test func competingPayloadAndDamagedServerPayloadCannotBeReplaced() async throws {
        let event = CompletionTestData.event()
        let completed = try CompletionTestData.completed(event)
        let competing = try CompletionTestData.completed(event)
        let access = CompletionRecordFake()
        try access.install(completed)
        let writer = MovieNightEventCloudWriter(access: access)
        let id = CKRecord.ID(recordName: event.id.uuidString)
        let original = access.stored?[MovieNightCloudCompletionField.name] as? String
        await #expect(throws: MovieNightCompletionError.conflict) {
            try await writer.save(competing, groupID: event.groupId, recordID: id, parent: nil)
        }
        #expect(access.saveCount == 0)
        #expect(access.stored?[MovieNightCloudCompletionField.name] as? String == original)
        let damaged = "{\"schemaVersion\":999,\"future\":\"preserve\"}"
        access.stored?[MovieNightCloudCompletionField.name] = damaged as CKRecordValue
        await #expect(throws: MovieNightCompletionError.unsupportedVersion) {
            try await writer.save(completed, groupID: event.groupId, recordID: id, parent: nil)
        }
        // An ordinary update can still preserve an opaque field exactly.
        try await writer.save(event, groupID: event.groupId, recordID: id, parent: nil)
        #expect(access.stored?[MovieNightCloudCompletionField.name] as? String == damaged)
        let record = try #require(access.stored)
        let decoded = MovieNightCloudCompletionField.decode(record)
        #expect(decoded?.cloudString == damaged)
    }

    @Test func concurrentCompletionBetweenFetchAndSaveFailsVersionCheckThenReportsConflict() async throws {
        let event = CompletionTestData.event()
        let completed = try CompletionTestData.completed(event)
        let competing = try CompletionTestData.completed(event)
        let access = CompletionRecordFake()
        try access.install(event)
        access.beforeSave = { try access.install(competing) }
        let writer = MovieNightEventCloudWriter(access: access)
        let id = CKRecord.ID(recordName: event.id.uuidString)
        await #expect(throws: MovieNightCompletionError.recordVersionChanged) {
            try await writer.save(completed, groupID: event.groupId, recordID: id, parent: nil)
        }
        await #expect(throws: MovieNightCompletionError.conflict) {
            try await writer.save(completed, groupID: event.groupId, recordID: id, parent: nil)
        }
        #expect(access.saveCount == 0)
        #expect(access.stored?[MovieNightCloudCompletionField.name] as? String == competing.completionPayload?.cloudString)
    }

    @Test func concurrentCreationCannotBypassConditionalSave() async throws {
        let event = CompletionTestData.event()
        let completed = try CompletionTestData.completed(event)
        let competing = try CompletionTestData.completed(event)
        let access = CompletionRecordFake()
        access.beforeSave = { try access.install(competing) }
        await #expect(throws: MovieNightCompletionError.recordVersionChanged) {
            try await MovieNightEventCloudWriter(access: access).save(completed, groupID: event.groupId,
                recordID: CKRecord.ID(recordName: event.id.uuidString), parent: nil)
        }
        #expect(access.saveCount == 0)
        #expect(access.stored?[MovieNightCloudCompletionField.name] as? String == competing.completionPayload?.cloudString)
    }
}
