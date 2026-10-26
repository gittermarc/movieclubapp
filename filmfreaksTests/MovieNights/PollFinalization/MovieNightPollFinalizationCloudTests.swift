import CloudKit
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollFinalizationCloudTests {
    private func plan(_ poll: MovieNightPoll, index: Int = 0) throws -> MovieNightPollFinalizationPlan {
        let options = try poll.dateContent().options
        return try MovieNightPollFinalizationPlan(baseline: poll, selectedOptionID: options[index].id,
            actorID: poll.creatorID, actorName: "Ersteller", memberIDs: [poll.creatorID], ballots: [], now: PollCloudTestData.now)
    }

    @Test func twoDeviceSelectionsHaveExactlyOneConditionalWinner() async throws {
        let poll = try PollCloudTestData.poll()
        let first = try plan(poll)
        let second = try plan(poll, index: 1)
        let access = FinalizationCloudTestAccess()
        try access.install(poll)
        let writer = MovieNightPollFinalizationCloudWriter(access: access, now: { PollCloudTestData.now })
        access.beforeSave = { _ in
            _ = try await writer.claim(second, zoneID: nil, parent: nil, isCurrent: { true })
        }
        await #expect(throws: MovieNightPollFinalizationCloudError.sourceConflict) {
            _ = try await writer.claim(first, zoneID: nil, parent: nil, isCurrent: { true })
        }
        let won = try await writer.claim(second, zoneID: nil, parent: nil, isCurrent: { true })
        let frozen = try won.finalizationPlan()
        #expect(frozen == second)
        #expect(access.saves == 1)
        #expect(access.eventCount() == 0)
        _ = try await writer.deliver(second, zoneID: nil, parent: nil, isCurrent: { true })
        #expect(access.eventCount() == 1)
        #expect(access.records[CKRecord.ID(recordName: poll.resultEventID.uuidString)] != nil)
    }

    @Test func lostClaimCreateAndFinalAcknowledgementsReadBackTheSamePlan() async throws {
        let poll = try PollCloudTestData.poll()
        let selected = try plan(poll)
        let access = FinalizationCloudTestAccess()
        try access.install(poll)
        access.loseAcknowledgements = [1, 3, 4]
        let writer = MovieNightPollFinalizationCloudWriter(access: access, now: { PollCloudTestData.now })
        let claimed = try await writer.claim(selected, zoneID: nil, parent: nil, isCurrent: { true })
        let claimPlan = try claimed.finalizationPlan()
        #expect(claimPlan == selected)
        let resolved = try await writer.deliver(selected, zoneID: nil, parent: nil, isCurrent: { true })
        let status = try resolved.status()
        #expect(status == .resolved)
        #expect(access.saves == 4)
        #expect(access.eventCount() == 1)
        let repeated = try await writer.deliver(selected, zoneID: nil, parent: nil, isCurrent: { true })
        #expect(repeated == resolved)
        #expect(access.saves == 4)
        #expect(access.eventCount() == 1)
    }

    @Test func priorDeliveryFenceWithMissingTargetPausesAcrossNewWriterLifetime() async throws {
        let poll = try PollCloudTestData.poll()
        let selected = try plan(poll)
        let access = FinalizationCloudTestAccess()
        try access.install(try selected.deliveryPoll(attemptID: UUID()))
        let writer = MovieNightPollFinalizationCloudWriter(access: access)
        await #expect(throws: MovieNightPollFinalizationCloudError.ambiguousMissingTarget) {
            _ = try await writer.deliver(selected, zoneID: nil, parent: nil, isCurrent: { true })
        }
        #expect(access.saves == 0)
        #expect(access.eventCount() == 0)
    }

    @Test func editedAndDeletedResultsAreNeverReplacedOrRecreated() async throws {
        let poll = try PollCloudTestData.poll()
        let selected = try plan(poll)
        let access = FinalizationCloudTestAccess()
        try access.install(poll)
        let writer = MovieNightPollFinalizationCloudWriter(access: access, now: { PollCloudTestData.now })
        _ = try await writer.claim(selected, zoneID: nil, parent: nil, isCurrent: { true })
        _ = try await writer.deliver(selected, zoneID: nil, parent: nil, isCurrent: { true })
        var edited = selected.resultEvent
        edited.note = "Spätere bewusste Bearbeitung"
        try access.install(edited)
        let saves = access.saves
        await #expect(throws: MovieNightPollFinalizationCloudError.targetConflict) {
            _ = try await writer.deliver(selected, zoneID: nil, parent: nil, isCurrent: { true })
        }
        #expect(access.saves == saves)
        let id = CKRecord.ID(recordName: selected.resultEvent.id.uuidString)
        access.records.removeValue(forKey: id)
        await #expect(throws: MovieNightPollFinalizationCloudError.ambiguousMissingTarget) {
            _ = try await writer.deliver(selected, zoneID: nil, parent: nil, isCurrent: { true })
        }
        #expect(access.saves == saves)
        #expect(access.eventCount() == 0)
    }

    @Test func foreignTargetAndExpiredSelectionNeverCreateAResult() async throws {
        let poll = try PollCloudTestData.poll()
        let selected = try plan(poll)
        let access = FinalizationCloudTestAccess()
        try access.install(poll)
        let expired = MovieNightPollFinalizationCloudWriter(access: access, now: { selected.resultEvent.proposedStart })
        await #expect(throws: MovieNightPollFinalizationCloudError.sourceConflict) {
            _ = try await expired.claim(selected, zoneID: nil, parent: nil, isCurrent: { true })
        }
        #expect(access.saves == 0)
        let writer = MovieNightPollFinalizationCloudWriter(access: access, now: { PollCloudTestData.now })
        _ = try await writer.claim(selected, zoneID: nil, parent: nil, isCurrent: { true })
        var foreign = selected.resultEvent
        foreign.proposerUserId = UUID()
        try access.install(foreign)
        await #expect(throws: MovieNightPollFinalizationCloudError.targetConflict) {
            _ = try await writer.deliver(selected, zoneID: nil, parent: nil, isCurrent: { true })
        }
        #expect(access.saves == 1)
        #expect(access.eventCount() == 1)
    }

    @Test func invalidatedOriginalConsumerCannotClaimAfterFetch() async throws {
        let poll = try PollCloudTestData.poll()
        let selected = try plan(poll)
        let access = FinalizationCloudTestAccess()
        try access.install(poll)
        var isCurrent = true
        access.afterFetch = { _ in isCurrent = false }
        await #expect(throws: MovieNightPollError.invalidContext) {
            _ = try await MovieNightPollFinalizationCloudWriter(access: access, now: { PollCloudTestData.now })
                .claim(selected, zoneID: nil, parent: nil, isCurrent: { isCurrent })
        }
        #expect(access.saves == 0)
    }
}
