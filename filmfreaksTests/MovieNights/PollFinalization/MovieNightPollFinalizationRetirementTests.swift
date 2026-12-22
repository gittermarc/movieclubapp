import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollFinalizationRetirementTests {
    @Test func explicitlyRetiredUnclaimedIntentRemainsAuditAndNeverRegainsClaimRights() async throws {
        try await withPlanningFixture { f in
            let poll = try await PollFinalizationTestSupport.seed(f)
            let first = try plan(poll, option: 0, fixture: f)
            _ = try await intent(first, fixture: f)
            let beforeRetirement = try await f.local.loadConfirmed()
            let retired = try await f.local.retireFinalizationIntent(first, permit: MovieNightCompletionPermit())
            #expect(retired.record.isRetired && retired.record.phase == .intent)
            #expect(retired.snapshot.eventsByGroup[f.group] == [f.event])
            try await f.local.commitSnapshot(beforeRetirement)
            let afterOldEcho = try await f.local.loadConfirmed()
            #expect(afterOldEcho.pollFinalizations.first?.isRetired == true)
            await #expect(throws: MovieNightPollError.conflict) { _ = try await intent(first, fixture: f) }
            let oldClaim = try first.claimedPoll
            await #expect(throws: MovieNightPollError.conflict) {
                _ = try await f.local.acceptFinalizationClaim(first, poll: oldClaim,
                    permit: MovieNightCompletionPermit())
            }
            let replacement = try plan(poll, option: 1, fixture: f)
            let accepted = try await intent(replacement, fixture: f)
            #expect(accepted.record.plan == replacement && !accepted.record.isRetired)
            #expect(accepted.snapshot.pollFinalizations.count == 2)
            try await f.local.commitSnapshot(accepted.snapshot)
            let restarted = MovieNightLocalPersistence(baseDirectory: f.resources.rootURL.appendingPathComponent("nights"))
            let saved = try await restarted.loadConfirmed()
            let active = saved.pollFinalizations.filter { !$0.isRetired }
            let audit = saved.pollFinalizations.filter { $0.isRetired }
            #expect(active.count == 1 && active.first?.plan == replacement)
            #expect(audit.count == 1 && audit.first?.plan == first)
        }
    }

    @Test func anAlreadyClaimedDecisionCannotBeRetiredToChooseADifferentOption() async throws {
        try await withPlanningFixture { f in
            let poll = try await PollFinalizationTestSupport.seed(f)
            let first = try plan(poll, option: 0, fixture: f)
            _ = try await intent(first, fixture: f)
            let claim = try first.claimedPoll
            _ = try await f.local.acceptFinalizationClaim(first, poll: claim,
                permit: MovieNightCompletionPermit())
            await #expect(throws: MovieNightPollError.conflict) {
                _ = try await f.local.retireFinalizationIntent(first, permit: MovieNightCompletionPermit())
            }
            let replacement = try plan(poll, option: 1, fixture: f)
            await #expect(throws: MovieNightPollError.conflict) { _ = try await intent(replacement, fixture: f) }
            let saved = try await f.local.loadConfirmed()
            #expect(saved.pollFinalizations.count == 1)
            #expect(saved.pollFinalizations.first?.phase == .claimed)
            #expect(saved.pollFinalizations.first?.isRetired == false)
            #expect(saved.eventsByGroup[f.group] == [f.event])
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

extension MovieNightPollFinalizationRetirementTests {
    @Test func aNewVoteOnDiskStopsAnUnclaimedChoiceButKeepsItsExplicitRetirementAvailable() async throws {
        try await withPlanningFixture { f in
            let poll = try await PollFinalizationTestSupport.seed(f)
            let first = try plan(poll, option: 0, fixture: f)
            _ = try await intent(first, fixture: f)
            let newer = try PollTestSupport.ballot(poll: poll, memberID: f.namesake.id, decision: .no)
            var disk = try await f.local.loadConfirmed()
            disk.pollBallotsByGroup[f.group] = [newer]
            try await f.local.writeVerified(disk)
            let claim = try first.claimedPoll
            await #expect(throws: MovieNightPollError.conflict) {
                _ = try await f.local.acceptFinalizationClaim(first, poll: claim,
                    permit: MovieNightCompletionPermit(), requireFuture: true, now: PollTestSupport.now)
            }
            let blocked = try await f.local.loadConfirmed()
            #expect(blocked.pollFinalizations.first?.phase == .intent)
            #expect(blocked.pollFinalizations.first?.plan == first)
            #expect(blocked.eventsByGroup[f.group] == [f.event])
            let retired = try await f.local.retireFinalizationIntent(first, permit: MovieNightCompletionPermit())
            #expect(retired.record.isRetired && retired.record.plan == first)
            #expect(retired.snapshot.pollBallotsByGroup[f.group] == [newer])
        }
    }
}
