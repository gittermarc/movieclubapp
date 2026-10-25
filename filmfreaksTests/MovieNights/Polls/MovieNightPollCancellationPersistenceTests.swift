import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollCancellationPersistenceTests {
    @Test func malformedCloudRecordDeletionIsMonotonicAndScopedToOriginalGroup() async throws {
        let resources = DataSafetyResources(component: "poll-opaque-delete")
        defer { try? resources.dispose() }
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let first = MovieNightPollCloudOpaqueRecord(recordType: "MovieNightPoll", recordName: "malformed-name",
            groupID: "A", archive: Data([4, 5, 6]), message: "Beschädigt")
        let second = MovieNightPollCloudOpaqueRecord(recordType: "MovieNightPoll", recordName: "malformed-name",
            groupID: "B", archive: Data([7, 8, 9]), message: "Beschädigt")
        var before = MovieNightLocalPersistence.Snapshot.empty()
        before.pollCloudOpaqueRecords = [first, second]
        try await local.commitSnapshot(before)
        var deleted = before
        deleted.pollCloudOpaqueRecords = [second]
        deleted.pollRemovedKeys.insert(MovieNightPollOpaqueTombstone.key(groupID: "A", recordName: first.recordName))
        _ = try await local.commitPollRead(deleted, backfillKey: nil, permit: MovieNightCompletionPermit())
        try await local.commitSnapshot(before)
        let saved = try await local.loadConfirmed()
        #expect(saved.pollCloudOpaqueRecords == [second])
    }

    @Test func remoteCancellationWinsAgainstPendingLocalMetadataAndCannotBeReopenedByOldSnapshot() async throws {
        let resources = DataSafetyResources(component: "poll-cancel-merge")
        defer { try? resources.dispose() }
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let poll = try PollSyncTestSupport.poll(group: "club", actor: UUID())
        _ = try await PollPersistenceTestSupport.commit(PollSyncTestSupport.record(poll), to: local)
        let original = try await local.loadConfirmed()
        let localEdit = try PollSyncTestSupport.update(poll)
        _ = try await PollPersistenceTestSupport.commit(localEdit, to: local)
        let cancel = try PollSyncTestSupport.update(poll, cancel: true)
        var remote = original
        remote.pollsByGroup["club"] = [try #require(cancel.poll)]
        _ = try await local.commitPollRead(remote, backfillKey: nil, permit: MovieNightCompletionPermit())
        try await local.commitSnapshot(original)
        let saved = try await local.loadConfirmed()
        let current = try #require(saved.pollsByGroup["club"]?.first)
        #expect(try current.status() == .cancelled)
        #expect(saved.pollRecords.count == 2)
        let pendingEdit = PollPersistenceTestSupport.record(saved.pollRecords, groupID: "club", operationID: localEdit.id)
        #expect(pendingEdit?.cloudPending == true)
    }

    @Test func confirmedDeletesRevokeOldCreatesAndLateBallotsAcrossRestart() async throws {
        let resources = DataSafetyResources(component: "poll-delete-recovery")
        defer { try? resources.dispose() }
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let poll = try PollSyncTestSupport.poll(group: "club", actor: UUID())
        let create = PollSyncTestSupport.record(poll)
        _ = try await PollPersistenceTestSupport.commit(create, to: local)
        let before = try await local.loadConfirmed()
        var deleted = before
        deleted.pollsByGroup["club"] = []
        deleted.pollRemovedKeys.insert(MovieNightPollIdentity.pollRecordName(groupID: poll.groupId, pollID: poll.id))
        _ = try await local.commitPollRead(deleted, backfillKey: nil, permit: MovieNightCompletionPermit())
        try await local.commitSnapshot(before)
        let restarted = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let saved = try await restarted.loadConfirmed()
        #expect((saved.pollsByGroup[poll.groupId] ?? []).isEmpty)
        let removedKey = MovieNightPollIdentity.pollRecordName(groupID: poll.groupId, pollID: poll.id)
        #expect(saved.pollRemovedKeys.contains(removedKey))
        #expect(saved.pollRecords.count == 1)
        let removedValue = PollPersistenceTestSupport.record(saved.pollRecords,
            groupID: poll.groupId, operationID: create.id)
        let removedRecord = try #require(removedValue)
        #expect(removedRecord.command == create.command)
        #expect(removedRecord.sourceRemoved == true)
        await #expect(throws: MovieNightPollError.conflict) {
            _ = try await PollPersistenceTestSupport.commit(create, to: restarted)
        }
        let content = try poll.dateContent()
        let option = try #require(content.options.first)
        let late = try PollSyncTestSupport.ballot(poll: poll, member: UUID(), answers: [.init(optionID: option.id, decision: .yes)])
        await #expect(throws: MovieNightPollError.conflict) {
            _ = try await PollPersistenceTestSupport.commit(late, to: restarted)
        }
    }
}
