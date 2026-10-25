import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollReadMergeTests {
    @Test func completeAbsenceRemovesKnownRowsButDeltaAbsenceAndPendingCreatesRemain() throws {
        let actor = UUID()
        let pending = try PollSyncTestSupport.poll(group: "club", actor: actor)
        let known = try PollSyncTestSupport.poll(group: "club", actor: actor)
        var snapshot = MovieNightLocalPersistence.Snapshot.empty()
        snapshot.pollsByGroup["club"] = [pending, known]
        snapshot.pollRecords = [PollSyncTestSupport.record(pending)]
        try MovieNightPollReadMerge.apply(MovieNightPollCloudBatch(), groupID: "club", to: &snapshot)
        #expect(snapshot.pollsByGroup["club"]?.count == 2)
        #expect(snapshot.pollRemovedKeys.isEmpty)
        var full = MovieNightPollCloudBatch()
        full.isFullSnapshot = true
        try MovieNightPollReadMerge.apply(full, groupID: "club", to: &snapshot)
        #expect(snapshot.pollsByGroup["club"] == [pending])
        let removedName = MovieNightPollIdentity.pollRecordName(groupID: "club", pollID: known.id)
        let pendingName = MovieNightPollIdentity.pollRecordName(groupID: "club", pollID: pending.id)
        #expect(snapshot.pollRemovedKeys.contains(removedName))
        #expect(!snapshot.pollRemovedKeys.contains(pendingName))
    }

    @Test func backfillFollowedByDeltaCancellationDeleteAndOpaqueNeighbourIsLossless() throws {
        let actor = UUID()
        let poll = try PollSyncTestSupport.poll(group: "club", actor: actor)
        let deleted = try PollSyncTestSupport.poll(group: "club", actor: actor)
        var backfill = MovieNightPollCloudBatch()
        backfill.polls = [poll, deleted]
        backfill.isFullSnapshot = true
        let cancel = try PollSyncTestSupport.update(poll, cancel: true)
        let cancelled = try #require(cancel.poll)
        let opaque = MovieNightPollCloudOpaqueRecord(recordType: "MovieNightPoll", recordName: "opaque-neighbour",
            groupID: "club", archive: Data([1, 2, 3]), message: "Unbekannt")
        var delta = MovieNightPollCloudBatch()
        delta.polls = [cancelled]
        delta.deletedPollIDs = [deleted.id]
        delta.opaqueRecords = [opaque]
        let combined = MovieNightPollReadMerge.combined([backfill, delta])
        var snapshot = MovieNightLocalPersistence.Snapshot.empty()
        try MovieNightPollReadMerge.apply(combined, groupID: "club", to: &snapshot)
        #expect(snapshot.pollsByGroup["club"] == [cancelled])
        #expect(snapshot.pollCloudOpaqueRecords == [opaque])
        #expect(snapshot.pollRemovedKeys.count == 1)
        var oldEcho = MovieNightPollCloudBatch()
        oldEcho.polls = [poll, deleted]
        try MovieNightPollReadMerge.apply(oldEcho, groupID: "club", to: &snapshot)
        #expect(snapshot.pollsByGroup["club"] == [cancelled])
    }

    @Test func identicalIDsInAnotherGroupAndForeignPartialBatchesCannotChangeNeighbours() throws {
        let actor = UUID(), id = UUID()
        let first = try PollSyncTestSupport.poll(group: "A", actor: actor, id: id)
        let second = try PollSyncTestSupport.poll(group: "B", actor: actor, id: id)
        var snapshot = MovieNightLocalPersistence.Snapshot.empty()
        snapshot.pollsByGroup = ["A": [first], "B": [second]]
        var deletion = MovieNightPollCloudBatch()
        deletion.deletedPollIDs = [id]
        try MovieNightPollReadMerge.apply(deletion, groupID: "A", to: &snapshot)
        #expect(snapshot.pollsByGroup["A"]?.isEmpty == true)
        #expect(snapshot.pollsByGroup["B"] == [second])
        let before = snapshot
        var wrong = MovieNightPollCloudBatch()
        wrong.polls = [second]
        #expect(throws: MovieNightPollError.unreadable) {
            try MovieNightPollReadMerge.apply(wrong, groupID: "A", to: &snapshot)
        }
        #expect(snapshot == before)
    }

    @Test func pendingLatestWithdrawalSurvivesOlderRemoteEchoAtActualDiskBoundary() async throws {
        let resources = DataSafetyResources(component: "poll-read-pending-withdrawal")
        defer { try? resources.dispose() }
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let actor = UUID()
        let poll = try PollSyncTestSupport.poll(group: "club", actor: actor)
        _ = try await PollPersistenceTestSupport.commit(PollSyncTestSupport.record(poll), to: local)
        let content = try poll.dateContent()
        let option = try #require(content.options.first)
        let first = try PollSyncTestSupport.ballot(poll: poll, member: actor, answers: [.init(optionID: option.id, decision: .yes)])
        _ = try await PollPersistenceTestSupport.commit(first, to: local)
        let withdrawal = try PollSyncTestSupport.ballot(poll: poll, member: actor, previous: first.ballot, answers: [])
        _ = try await PollPersistenceTestSupport.commit(withdrawal, to: local)
        var incoming = try await local.loadConfirmed()
        var echo = MovieNightPollCloudBatch()
        echo.ballots = [try #require(first.ballot)]
        try MovieNightPollReadMerge.apply(echo, groupID: "club", to: &incoming)
        _ = try await local.commitPollRead(incoming, backfillKey: nil, permit: MovieNightCompletionPermit())
        let saved = try await local.loadConfirmed()
        let expected = try #require(withdrawal.ballot)
        #expect(saved.pollBallotsByGroup["club"] == [expected])
    }
}
