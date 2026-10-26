import CloudKit
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollFinalizationCloudRecoveryTests {
    private func plan(_ poll: MovieNightPoll) throws -> MovieNightPollFinalizationPlan {
        let content = try poll.dateContent()
        return try MovieNightPollFinalizationPlan(baseline: poll,
            selectedOptionID: content.options[0].id, actorID: poll.creatorID,
            actorName: "Ersteller", memberIDs: [poll.creatorID], ballots: [], now: PollCloudTestData.now)
    }

    @Test func interruptionAfterFenceCannotTurnIntoAnUnprovenRecreation() async throws {
        let poll = try PollCloudTestData.poll()
        let selected = try plan(poll)
        let access = FinalizationCloudTestAccess()
        try access.install(poll)
        let writer = MovieNightPollFinalizationCloudWriter(access: access, now: { PollCloudTestData.now })
        _ = try await writer.claim(selected, zoneID: nil, parent: nil, isCurrent: { true })
        access.interruptEventCreates = true
        await #expect(throws: MovieNightPollFinalizationCloudError.ambiguousMissingTarget) {
            _ = try await writer.deliver(selected, zoneID: nil, parent: nil, isCurrent: { true })
        }
        #expect(access.saves == 2)
        access.interruptEventCreates = false
        let restarted = MovieNightPollFinalizationCloudWriter(access: access)
        await #expect(throws: MovieNightPollFinalizationCloudError.ambiguousMissingTarget) {
            _ = try await restarted.deliver(selected, zoneID: nil, parent: nil, isCurrent: { true })
        }
        #expect(access.saves == 2)
        #expect(access.eventCount() == 0)
    }

    @Test func cancelledOrDisappearedPollCannotBeClaimed() async throws {
        let poll = try PollCloudTestData.poll()
        let selected = try plan(poll)
        let access = FinalizationCloudTestAccess()
        var cancelled = poll
        cancelled.statusPayload = try .init(MovieNightPollStatusContent(status: .cancelled))
        cancelled.revision = UUID()
        try access.install(cancelled)
        let writer = MovieNightPollFinalizationCloudWriter(access: access, now: { PollCloudTestData.now })
        await #expect(throws: MovieNightPollFinalizationCloudError.sourceConflict) {
            _ = try await writer.claim(selected, zoneID: nil, parent: nil, isCurrent: { true })
        }
        access.records.removeAll()
        await #expect(throws: MovieNightPollFinalizationCloudError.sourceConflict) {
            _ = try await writer.claim(selected, zoneID: nil, parent: nil, isCurrent: { true })
        }
        #expect(access.saves == 0)
    }

    @Test func parallelLateBallotDoesNotRewriteFrozenClaimEvaluation() async throws {
        let poll = try PollCloudTestData.poll()
        let selected = try plan(poll)
        let access = FinalizationCloudTestAccess()
        try access.install(poll)
        let writer = MovieNightPollFinalizationCloudWriter(access: access, now: { PollCloudTestData.now })
        let late = try PollCloudTestData.ballot(poll, member: poll.creatorID, decisions: [.yes, .yes])
        let receipt = PollCloudTestData.vote(poll, replacement: late)
        access.beforeSave = { _ in
            _ = try await writer.claim(selected, zoneID: nil, parent: nil, isCurrent: { true })
        }
        try await MovieNightPollCloudWriter(access: access).save([receipt],
            zoneID: nil, parent: nil, isCurrent: { true })
        let resolved = try await writer.deliver(selected, zoneID: nil, parent: nil, isCurrent: { true })
        let frozen = try resolved.finalizationPlan()
        #expect(frozen?.evaluation == selected.evaluation)
        #expect(frozen?.ballots.isEmpty == true)
        #expect(access.eventCount() == 1)
        let ballotCount = access.records.values.filter { $0.recordType == "MovieNightPollBallot" }.count
        let responseCount = access.records.values.filter { $0.recordType == "MovieNightResponse" }.count
        #expect(ballotCount == 1)
        #expect(responseCount == 0)
    }

    @Test func unknownCompletionOnReservedTargetIsPreservedAndBlocksReplay() async throws {
        let poll = try PollCloudTestData.poll()
        let selected = try plan(poll)
        let access = FinalizationCloudTestAccess()
        try access.install(try selected.claimedPoll)
        try access.install(selected.resultEvent)
        let id = CKRecord.ID(recordName: selected.resultEvent.id.uuidString)
        let record = try #require(access.records[id])
        let unknown = "{\"schemaVersion\":99,\"future\":\"preserve\"}"
        record["completionPayload"] = unknown as CKRecordValue
        let writer = MovieNightPollFinalizationCloudWriter(access: access)
        await #expect(throws: MovieNightPollFinalizationCloudError.targetConflict) {
            _ = try await writer.deliver(selected, zoneID: nil, parent: nil, isCurrent: { true })
        }
        #expect(access.records[id]?["completionPayload"] as? String == unknown)
        #expect(access.saves == 0)
    }

    @Test func recoveryChecksActualTargetBeforePublishingMissingLocalEvent() async throws {
        let poll = try PollCloudTestData.poll()
        let selected = try plan(poll)
        let claimed = try selected.claimedPoll
        let access = FinalizationCloudTestAccess()
        try access.install(claimed)
        let writer = MovieNightPollFinalizationCloudWriter(access: access)
        try await writer.checkTarget(selected, poll: claimed, zoneID: nil, isCurrent: { true })
        // A stale unfenced consumer must observe the actual server fence.
        try access.install(try selected.deliveryPoll(attemptID: UUID()))
        await #expect(throws: MovieNightPollFinalizationCloudError.ambiguousMissingTarget) {
            try await writer.checkTarget(selected, poll: claimed, zoneID: nil, isCurrent: { true })
        }
        try access.install(selected.resultEvent)
        try await writer.checkTarget(selected, poll: claimed, zoneID: nil, isCurrent: { true })
        var edited = selected.resultEvent
        edited.note = "Nachträglich geändert"
        try access.install(edited)
        await #expect(throws: MovieNightPollFinalizationCloudError.targetConflict) {
            try await writer.checkTarget(selected, poll: claimed, zoneID: nil, isCurrent: { true })
        }
        #expect(access.saves == 0)
    }

    @Test func lostSourceAcknowledgementsConfirmOnlyExactClaimedAncestorWithoutReopening() async throws {
        let poll = try PollCloudTestData.poll()
        var updated = poll
        updated.title = "Zuletzt gelesener Titel"
        updated.revision = UUID()
        let create = PollCloudTestData.create(poll)
        let edit = PollCloudTestData.update(poll, updated)
        let access = FinalizationCloudTestAccess()
        access.loseAcknowledgements = [1, 2]
        let sourceWriter = MovieNightPollCloudWriter(access: access)
        await #expect(throws: FinalizationCloudTestAccess.Failure.lostAcknowledgement) {
            try await sourceWriter.save([create], zoneID: nil, parent: nil, isCurrent: { true })
        }
        await #expect(throws: FinalizationCloudTestAccess.Failure.lostAcknowledgement) {
            try await sourceWriter.save([create, edit], zoneID: nil, parent: nil, isCurrent: { true })
        }
        let selected = try plan(updated)
        let writer = MovieNightPollFinalizationCloudWriter(access: access, now: { PollCloudTestData.now })
        let claimed = try await writer.claim(selected, zoneID: nil, parent: nil, isCurrent: { true })
        try await sourceWriter.save([create, edit], zoneID: nil, parent: nil, isCurrent: { true })
        #expect(access.saves == 3)
        let id = CKRecord.ID(recordName: MovieNightPollIdentity.pollRecordName(groupID: poll.groupId, pollID: poll.id))
        let storedRecord = try #require(access.records[id])
        let stillClaimed = try MovieNightPollRecordCodec.poll(storedRecord, groupID: poll.groupId)
        #expect(stillClaimed == claimed)
        _ = try await writer.deliver(selected, zoneID: nil, parent: nil, isCurrent: { true })
        let saves = access.saves
        try await sourceWriter.save([create, edit], zoneID: nil, parent: nil, isCurrent: { true })
        #expect(access.saves == saves)
        #expect(access.eventCount() == 1)
        let cancelCommand = try MovieNightPollCommand.cancel(baseline: updated, now: PollCloudTestData.now)
        guard case .update(_, let cancelled) = cancelCommand.mutation else {
            Issue.record("Die Abbruchaktion muss ein Pollupdate sein.")
            return
        }
        let cancellation = PollCloudTestData.update(updated, cancelled)
        await #expect(throws: MovieNightPollError.conflict) {
            try await sourceWriter.save([create, edit, cancellation], zoneID: nil, parent: nil, isCurrent: { true })
        }
        #expect(access.saves == saves)
    }
}
