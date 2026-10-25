import CloudKit
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollBackfillReaderTests {
    @Test func bothTypesMustFinishBeforeFullBackfillCanBeAcknowledged() async throws {
        let poll = try PollCloudTestData.poll()
        let access = PollCloudRecordAccess()
        try access.install(poll)
        let values = Array(access.records.values)
        var requested: [String] = []
        let reader = MovieNightPollBackfillReader { type, group in
            #expect(group == poll.groupId)
            requested.append(type)
            if type == "MovieNightPollBallot" { throw MovieNightPollCloudProblem.unavailable }
            return values
        }
        await #expect(throws: MovieNightPollCloudProblem.unavailable) {
            _ = try await reader.read(groupID: poll.groupId)
        }
        #expect(requested == ["MovieNightPoll", "MovieNightPollBallot"])
    }

    @Test func malformedNeighborIsArchivedWithoutLosingReadablePoll() async throws {
        let poll = try PollCloudTestData.poll()
        let access = PollCloudRecordAccess()
        try access.install(poll)
        let good = try #require(access.records.values.first)
        let badName = MovieNightPollIdentity.pollRecordName(groupID: poll.groupId, pollID: UUID())
        let bad = CKRecord(recordType: "MovieNightPoll", recordID: .init(recordName: badName))
        bad["groupId"] = poll.groupId as CKRecordValue
        bad["payload"] = "{broken: unchanged bytes" as CKRecordValue
        bad["futureField"] = Data([0, 1, 2, 255]) as CKRecordValue
        let reader = MovieNightPollBackfillReader { type, _ in type == "MovieNightPoll" ? [good, bad] : [] }
        let result = try await reader.read(groupID: poll.groupId)
        #expect(result.isFullSnapshot)
        #expect(result.polls == [poll])
        let opaque = try #require(result.opaqueRecords.first)
        #expect(opaque.recordName == badName)
        let decodedRecord = try NSKeyedUnarchiver.unarchivedObject(ofClass: CKRecord.self, from: opaque.archive)
        let restored = try #require(decodedRecord)
        #expect(restored["payload"] as? String == "{broken: unchanged bytes")
        #expect(restored["futureField"] as? Data == Data([0, 1, 2, 255]))
    }

    @Test func unknownTypedPayloadsRemainLosslessAndUneditable() throws {
        var poll = try PollCloudTestData.poll()
        poll.statusPayload = .init(cloudString: "{\"schemaVersion\":9,\"status\":\"future\",\"extra\":[1,2]}")
        poll.extraFields["futureEnvelope"] = .array([.string("retain"), .bool(true)])
        let name = MovieNightPollIdentity.pollRecordName(groupID: poll.groupId, pollID: poll.id)
        let record = CKRecord(recordType: "MovieNightPoll", recordID: .init(recordName: name))
        try MovieNightPollRecordCodec.apply(poll, to: record)
        let restored = try MovieNightPollRecordCodec.poll(record, groupID: poll.groupId)
        #expect(restored == poll)
        #expect(restored.statusPayload.cloudString == poll.statusPayload.cloudString)
        #expect(throws: MovieNightPollError.unreadable) { _ = try restored.status() }
    }

    @Test func queryIdentityMismatchIsAnIsolatedPreservedProblem() async throws {
        let poll = try PollCloudTestData.poll()
        let name = MovieNightPollIdentity.pollRecordName(groupID: "foreign", pollID: poll.id)
        let record = CKRecord(recordType: "MovieNightPoll", recordID: .init(recordName: name))
        try MovieNightPollRecordCodec.apply(poll, to: record)
        let reader = MovieNightPollBackfillReader { type, _ in type == "MovieNightPoll" ? [record] : [] }
        let result = try await reader.read(groupID: poll.groupId)
        #expect(result.polls.isEmpty)
        #expect(result.opaqueRecords.count == 1)
        #expect(result.isFullSnapshot)
    }

    @Test func prePollFixtureInitializersPreserveExplicitNotRequestedCapability() {
        let snapshot = CloudKitMovieNightStore.MovieNightSnapshot(events: [], responses: [], activity: [], presets: [])
        let changes = CloudKitMovieNightStore.MovieNightChanges(changedEvents: [], deletedEventIDs: [],
            changedResponses: [], deletedResponseIDs: [], changedActivity: [], deletedActivityIDs: [],
            changedPresets: [], deletedPresetIDs: [], isInitial: false)
        #expect(snapshot.pollRead == .notRequested)
        #expect(changes.pollRead == .notRequested)
        #expect(changes.commitToken == nil)
    }

    @Test func duplicatePagedIdentityIsNotACompletedBackfill() async throws {
        let poll = try PollCloudTestData.poll()
        let access = PollCloudRecordAccess()
        try access.install(poll)
        let record = try #require(access.records.values.first)
        let reader = MovieNightPollBackfillReader { type, _ in type == "MovieNightPoll" ? [record, record] : [] }
        do {
            _ = try await reader.read(groupID: poll.groupId)
            Issue.record("Duplicate identities must leave backfill unacknowledged")
        } catch let error as MovieNightPollCloudProblem {
            #expect(error.kind == .incomplete)
        }
    }
}
