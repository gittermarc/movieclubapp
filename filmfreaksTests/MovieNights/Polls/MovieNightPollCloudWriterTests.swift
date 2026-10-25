import CloudKit
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollCloudWriterTests {
    @Test func concurrentMembersSaveIndependentWholeBallots() async throws {
        let poll = try PollCloudTestData.poll()
        let access = PollCloudRecordAccess()
        try access.install(poll)
        let writer = MovieNightPollCloudWriter(access: access)
        let first = try PollCloudTestData.ballot(poll, member: UUID(), decisions: [.yes, .maybe])
        let second = try PollCloudTestData.ballot(poll, member: UUID(), decisions: [.no])
        let secondReceipt = PollCloudTestData.vote(poll, replacement: second)
        access.beforeSave = { _ in
            try await writer.save([secondReceipt], zoneID: nil, parent: nil, isCurrent: { true })
        }
        try await writer.save([PollCloudTestData.vote(poll, replacement: first)], zoneID: nil, parent: nil, isCurrent: { true })
        let firstRead = try access.ballot(poll, member: first.memberID)
        let secondRead = try access.ballot(poll, member: second.memberID)
        #expect(firstRead == first)
        #expect(secondRead == second)
        #expect(access.saveCount == 2)
    }

    @Test func sameMemberDeviceRaceConflictsWithoutInventedUnion() async throws {
        let poll = try PollCloudTestData.poll()
        let access = PollCloudRecordAccess()
        try access.install(poll)
        let writer = MovieNightPollCloudWriter(access: access)
        let initial = try PollCloudTestData.ballot(poll, member: UUID(), decisions: [.yes])
        try await writer.save([PollCloudTestData.vote(poll, replacement: initial)], zoneID: nil, parent: nil, isCurrent: { true })
        let first = try PollCloudTestData.ballot(poll, member: initial.memberID, decisions: [.maybe])
        let second = try PollCloudTestData.ballot(poll, member: initial.memberID, decisions: [.no, .yes])
        let firstReceipt = PollCloudTestData.vote(poll, baseline: initial, replacement: first)
        let secondReceipt = PollCloudTestData.vote(poll, baseline: initial, replacement: second)
        access.beforeSave = { _ in
            try await writer.save([secondReceipt], zoneID: nil, parent: nil, isCurrent: { true })
        }
        await #expect(throws: MovieNightPollError.conflict) {
            try await writer.save([firstReceipt], zoneID: nil, parent: nil, isCurrent: { true })
        }
        let actual = try access.ballot(poll, member: initial.memberID)
        #expect(actual == second)
        #expect(access.saveCount == 2)
    }

    @Test func withdrawalAndMatchingRetryRejectDelayedOldUpload() async throws {
        let poll = try PollCloudTestData.poll()
        let access = PollCloudRecordAccess()
        try access.install(poll)
        let writer = MovieNightPollCloudWriter(access: access)
        let initial = try PollCloudTestData.ballot(poll, member: UUID(), decisions: [.yes, .yes])
        let initialReceipt = PollCloudTestData.vote(poll, replacement: initial)
        try await writer.save([initialReceipt], zoneID: nil, parent: nil, isCurrent: { true })
        let withdrawal = try PollCloudTestData.ballot(poll, member: initial.memberID, decisions: [])
        let receipt = PollCloudTestData.vote(poll, baseline: initial, replacement: withdrawal)
        try await writer.save([receipt], zoneID: nil, parent: nil, isCurrent: { true })
        try await writer.save([initialReceipt, receipt], zoneID: nil, parent: nil, isCurrent: { true })
        #expect(access.saveCount == 2)
        await #expect(throws: MovieNightPollError.conflict) {
            try await writer.save([initialReceipt], zoneID: nil, parent: nil, isCurrent: { true })
        }
        let actual = try access.ballot(poll, member: initial.memberID)
        #expect(actual == withdrawal)
    }

    @Test func cancellationCannotBeReopenedByOldCreateOrMetadata() async throws {
        let poll = try PollCloudTestData.poll()
        let access = PollCloudRecordAccess()
        let writer = MovieNightPollCloudWriter(access: access)
        let create = PollCloudTestData.create(poll)
        try await writer.save([create], zoneID: nil, parent: nil, isCurrent: { true })
        var cancelled = poll
        cancelled.revision = UUID()
        cancelled.statusPayload = try .init(MovieNightPollStatusContent(status: .cancelled))
        let cancel = PollCloudTestData.update(poll, cancelled)
        try await writer.save([cancel], zoneID: nil, parent: nil, isCurrent: { true })
        try await writer.save([create, cancel], zoneID: nil, parent: nil, isCurrent: { true })
        await #expect(throws: MovieNightPollError.conflict) {
            try await writer.save([create], zoneID: nil, parent: nil, isCurrent: { true })
        }
        #expect(access.saveCount == 2)
    }

    @Test func originalAdmissionIsCheckedAfterFetch() async throws {
        let poll = try PollCloudTestData.poll()
        let access = PollCloudRecordAccess()
        var current = true
        access.afterFetch = { _ in current = false }
        await #expect(throws: MovieNightPollError.invalidContext) {
            try await MovieNightPollCloudWriter(access: access).save([PollCloudTestData.create(poll)],
                zoneID: nil, parent: nil, isCurrent: { current })
        }
        #expect(access.records.isEmpty)
        #expect(access.saveCount == 0)
    }

    @Test func identicalPollUUIDInAnotherGroupUsesAnotherCloudRecord() async throws {
        let id = UUID()
        let first = try PollCloudTestData.poll(group: "a.|雪", id: id)
        let second = try PollCloudTestData.poll(group: "a", id: id)
        let access = PollCloudRecordAccess()
        let writer = MovieNightPollCloudWriter(access: access)
        try await writer.save([PollCloudTestData.create(first)], zoneID: nil, parent: nil, isCurrent: { true })
        try await writer.save([PollCloudTestData.create(second)], zoneID: nil, parent: nil, isCurrent: { true })
        #expect(access.records.count == 2)
    }

    @Test func rootParentAndUnknownCloudFieldsSurviveMetadataEdit() async throws {
        let poll = try PollCloudTestData.poll(group: UUID().uuidString)
        let access = PollCloudRecordAccess()
        let writer = MovieNightPollCloudWriter(access: access)
        let zone = CKRecordZone.ID(zoneName: "group." + poll.groupId, ownerName: CKCurrentUserDefaultName)
        let rootID = CKRecord.ID(recordName: poll.groupId, zoneID: zone)
        let parent = CKRecord.Reference(recordID: rootID, action: .none)
        try await writer.save([PollCloudTestData.create(poll)], zoneID: zone, parent: parent, isCurrent: { true })
        let name = MovieNightPollIdentity.pollRecordName(groupID: poll.groupId, pollID: poll.id)
        let id = CKRecord.ID(recordName: name, zoneID: zone)
        let stored = try #require(access.records[id])
        stored["unrecognizedServerField"] = "preserve exactly" as CKRecordValue
        var edited = poll
        edited.title = "Neuer Titel"
        edited.revision = UUID()
        try await writer.save([PollCloudTestData.update(poll, edited)], zoneID: zone, parent: parent, isCurrent: { true })
        let actual = try #require(access.records[id])
        #expect(actual.parent?.recordID == rootID)
        #expect(actual["unrecognizedServerField"] as? String == "preserve exactly")
        #expect(access.records.count == 1)
        #expect(access.records.keys.allSatisfy { $0.recordName != poll.resultEventID.uuidString })
    }
}
