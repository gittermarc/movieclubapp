import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollFinalizationWinnerRecoveryTests {
    @Test func importedServerWinnerRetiresOnlyTheUnclaimedLocalLosingChoice() async throws {
        try await withPlanningFixture { f in
            let poll = try await PollFinalizationTestSupport.seed(f)
            let losing = try plan(poll, option: 0, fixture: f)
            let winner = try plan(poll, option: 1, fixture: f)
            _ = try await intent(losing, fixture: f)
            var incoming = try await f.local.loadConfirmed()
            let winnerClaim = try winner.claimedPoll
            incoming.pollsByGroup[f.group] = [winnerClaim]
            try await f.local.commitSnapshot(incoming)
            let accepted = try await intent(winner, fixture: f)
            let retired = accepted.snapshot.pollFinalizations.first { $0.id == losing.operationID }
            let current = accepted.snapshot.pollFinalizations.first { $0.id == winner.operationID }
            #expect(retired?.isRetired == true && retired?.phase == .intent)
            #expect(current?.isRetired == false && current?.plan == winner)
            #expect(accepted.snapshot.pollFinalizations.count == 2)
            await #expect(throws: MovieNightPollError.conflict) { _ = try await intent(losing, fixture: f) }
            _ = try await f.local.acceptFinalizationClaim(winner, poll: winnerClaim,
                permit: MovieNightCompletionPermit())
            _ = try await f.local.commitFinalizationEvent(winner, cloudPending: true,
                permit: MovieNightCompletionPermit())
            let saved = try await f.local.loadConfirmed()
            let targets = saved.eventsByGroup[f.group]?.filter { $0.id == poll.resultEventID }
            #expect(targets == [winner.resultEvent])
            #expect(targets?.first?.proposedStart != losing.resultEvent.proposedStart)
            #expect(saved.responsesByGroup[f.group]?.isEmpty ?? true)
        }
    }

    @Test func exactLateServerClaimCanRecoverRetiredIntentWithoutReauthorizingAnUnclaimedRetry() async throws {
        try await withPlanningFixture { f in
            let poll = try await PollFinalizationTestSupport.seed(f)
            let original = try plan(poll, option: 0, fixture: f)
            _ = try await intent(original, fixture: f)
            _ = try await f.local.retireFinalizationIntent(original, permit: MovieNightCompletionPermit())
            let retiredSnapshot = try await f.local.loadConfirmed()
            await #expect(throws: MovieNightPollError.conflict) { _ = try await intent(original, fixture: f) }
            var authoritative = retiredSnapshot
            let serverClaim = try original.claimedPoll
            authoritative.pollsByGroup[f.group] = [serverClaim]
            try await f.local.commitSnapshot(authoritative)
            let recovered = try await intent(original, fixture: f)
            #expect(recovered.record.phase == .claimed && !recovered.record.isRetired)
            #expect(recovered.record.poll == serverClaim)
            #expect(recovered.snapshot.pollFinalizations.count == 1)
            try await f.local.commitSnapshot(retiredSnapshot)
            let afterStaleRetirement = try await f.local.loadConfirmed()
            #expect(afterStaleRetirement.pollFinalizations.first?.phase == .claimed)
            #expect(afterStaleRetirement.pollFinalizations.first?.isRetired == false)
            let event = try await f.local.commitFinalizationEvent(original, cloudPending: true,
                permit: MovieNightCompletionPermit())
            let targets = event.snapshot.eventsByGroup[f.group]?.filter { $0.id == poll.resultEventID }
            #expect(targets == [original.resultEvent])
            #expect(event.record.id == original.operationID)
        }
    }

    private func plan(_ poll: MovieNightPoll, option index: Int,
                      fixture f: CompletionWorkflowFixture) throws -> MovieNightPollFinalizationPlan {
        let selected = try PollFinalizationTestSupport.option(poll, at: index)
        return try MovieNightPollFinalizationPlan(baseline: poll, selectedOptionID: selected.id,
            actorID: f.member.id, actorName: f.member.name, memberIDs: Set(f.users.users.map(\.id)),
            ballots: [], now: PollFinalizationTestSupport.now)
    }

    private func intent(_ plan: MovieNightPollFinalizationPlan,
                        fixture f: CompletionWorkflowFixture) async throws -> MovieNightLocalPersistence.FinalizationReceipt {
        try await f.local.commitFinalizationIntent(plan, activationID: f.movies.ratingWriteContext.activationID,
            profileActivationID: f.users.groupActivationID, permit: MovieNightCompletionPermit())
    }
}
