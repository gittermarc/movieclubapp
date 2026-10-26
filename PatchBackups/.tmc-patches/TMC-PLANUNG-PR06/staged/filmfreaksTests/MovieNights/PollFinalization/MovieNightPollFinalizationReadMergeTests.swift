import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollFinalizationReadMergeTests {
    @Test(arguments: [false, true])
    func actualServerClaimRemainsAuthoritativeOverPendingOriginalCommands(pendingCancellation: Bool) async throws {
        for serverResolved in [false, true] {
            try await withPlanningFixture { f in
                let poll = try await PollFinalizationTestSupport.seed(f)
                let option = try PollFinalizationTestSupport.option(poll)
                let plan = try MovieNightPollFinalizationPlan(baseline: poll, selectedOptionID: option.id,
                    actorID: f.member.id, actorName: f.member.name,
                    memberIDs: Set(f.users.users.map(\.id)), ballots: [], now: PollFinalizationTestSupport.now)
                if pendingCancellation {
                    let cancel = try MovieNightPollCommand.cancel(baseline: poll, now: PollFinalizationTestSupport.now)
                    let outcome = await f.nights.performPoll(cancel,
                        authority: f.planningAuthority(), now: PollFinalizationTestSupport.now)
                    #expect(outcome == .confirmed(cancel.id))
                }
                var saved = try await f.local.loadConfirmed()
                for index in saved.pollRecords.indices { saved.pollRecords[index].cloudPending = true }
                try await f.local.writeVerified(saved)
                let server: MovieNightPoll
                if serverResolved { server = try plan.resolvedPoll(deliveryAttemptID: UUID()) }
                else { server = try plan.claimedPoll }
                var incoming = saved
                incoming.pollsByGroup[f.group] = [server]
                try await f.local.commitSnapshot(incoming)
                let after = try await f.local.loadConfirmed()
                let merged = try #require(after.pollsByGroup[f.group]?.first)
                let mergedPlan = try merged.finalizationPlan()
                let status = try merged.status()
                #expect(mergedPlan == plan)
                #expect(status == (serverResolved ? .resolved : .claimed))
                #expect(after.pollRecords == saved.pollRecords)
                #expect(after.eventsByGroup[f.group] == [f.event])
                #expect(after.responsesByGroup == saved.responsesByGroup)
                #expect(after.pollFinalizations.isEmpty)
            }
        }
    }
}
