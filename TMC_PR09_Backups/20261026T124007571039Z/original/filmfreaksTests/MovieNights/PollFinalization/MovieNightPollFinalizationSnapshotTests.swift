import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollFinalizationSnapshotTests {
    @Test func legacyVersionFourReadsWithoutAnIntentAndNextConfirmedWriteUsesVersionFive() async throws {
        try await withPlanningFixture { f in
            let poll = try await PollFinalizationTestSupport.seed(f)
            let url = await f.local.fileURLForTesting()
            let original = try Data(contentsOf: url)
            let decoded = try JSONSerialization.jsonObject(with: original)
            var object = try #require(decoded as? [String: Any])
            object["schemaVersion"] = 4
            object.removeValue(forKey: "pollFinalizations")
            let legacyBytes = try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])
            try legacyBytes.write(to: url)
            let legacy = try await f.local.loadConfirmed()
            #expect(legacy.schemaVersion == 4 && legacy.pollFinalizations.isEmpty)
            #expect(legacy.pollsByGroup[f.group]?.first == poll)
            let option = try PollFinalizationTestSupport.option(poll)
            let plan = try MovieNightPollFinalizationPlan(baseline: poll, selectedOptionID: option.id,
                actorID: f.member.id, actorName: f.member.name,
                memberIDs: Set(f.users.users.map(\.id)), ballots: [], now: PollFinalizationTestSupport.now)
            _ = try await f.local.commitFinalizationIntent(plan,
                activationID: f.movies.ratingWriteContext.activationID,
                profileActivationID: f.users.groupActivationID, permit: MovieNightCompletionPermit())
            let written = try await f.local.loadConfirmed()
            #expect(written.schemaVersion == 5)
            #expect(written.pollFinalizations.first?.plan == plan)
            #expect(written.eventsByGroup == legacy.eventsByGroup)
            #expect(written.responsesByGroup == legacy.responsesByGroup)
        }
    }

    @Test(arguments: [false, true])
    func unknownReceiptVersionOrNestedAdditionRejectsTheStrictReadWithoutChangingBytes(nestedAddition: Bool) async throws {
        try await withPlanningFixture { f in
            _ = try await FinalizationQueueTestSupport.seedAccepted(f)
            let url = await f.local.fileURLForTesting()
            let original = try Data(contentsOf: url)
            let decoded = try JSONSerialization.jsonObject(with: original)
            var object = try #require(decoded as? [String: Any])
            var records = try #require(object["pollFinalizations"] as? [[String: Any]])
            #expect(records.count == 1)
            if nestedAddition {
                var plan = try #require(records[0]["plan"] as? [String: Any])
                plan["futureRecoveryInstruction"] = ["mustPreserve": true]
                records[0]["plan"] = plan
            } else {
                records[0]["schemaVersion"] = 991
            }
            object["pollFinalizations"] = records
            let unknown = try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])
            try unknown.write(to: url)
            await #expect(throws: (any Error).self) { _ = try await f.local.loadConfirmed() }
            let retained = try Data(contentsOf: url)
            #expect(retained == unknown)
        }
    }

    @Test func stalePreEventSnapshotCannotEraseAcceptedTargetButLaterKnownAbsenceFencesReplay() async throws {
        try await withPlanningFixture { f in
            let poll = try await PollFinalizationTestSupport.seed(f)
            let option = try PollFinalizationTestSupport.option(poll)
            let plan = try MovieNightPollFinalizationPlan(baseline: poll, selectedOptionID: option.id,
                actorID: f.member.id, actorName: f.member.name,
                memberIDs: Set(f.users.users.map(\.id)), ballots: [], now: PollFinalizationTestSupport.now)
            _ = try await f.local.commitFinalizationIntent(plan,
                activationID: f.movies.ratingWriteContext.activationID,
                profileActivationID: f.users.groupActivationID, permit: MovieNightCompletionPermit())
            let beforeEvent = try await f.local.loadConfirmed()
            let claim = try plan.claimedPoll
            _ = try await f.local.acceptFinalizationClaim(plan, poll: claim, permit: MovieNightCompletionPermit())
            _ = try await f.local.commitFinalizationEvent(plan, cloudPending: true,
                permit: MovieNightCompletionPermit())
            try await f.local.commitSnapshot(beforeEvent)
            var known = try await f.local.loadConfirmed()
            let target = known.eventsByGroup[f.group]?.first { $0.id == plan.resultEvent.id }
            #expect(target == plan.resultEvent)
            #expect(known.pollFinalizations.first?.phase == .eventCommitted)
            #expect(known.pollFinalizations.first?.targetRemoved == false)
            known.eventsByGroup[f.group]?.removeAll { $0.id == plan.resultEvent.id }
            try await f.local.commitSnapshot(known)
            let removed = try await f.local.loadConfirmed()
            let removedTarget = removed.eventsByGroup[f.group]?.first { $0.id == plan.resultEvent.id }
            #expect(removedTarget == nil)
            #expect(removed.pollFinalizations.first?.targetRemoved == true)
            await #expect(throws: MovieNightPollError.conflict) {
                _ = try await f.local.commitFinalizationEvent(plan, cloudPending: true,
                    permit: MovieNightCompletionPermit())
            }
            try await f.local.commitSnapshot(beforeEvent)
            let afterOldEcho = try await f.local.loadConfirmed()
            let echoedTarget = afterOldEcho.eventsByGroup[f.group]?.first { $0.id == plan.resultEvent.id }
            #expect(echoedTarget == nil)
            #expect(afterOldEcho.pollFinalizations.first?.targetRemoved == true)
        }
    }

    @Test func lateOpenSnapshotAndLateBallotCannotReopenOrRewriteTheResolvedDecision() async throws {
        try await withPlanningFixture { f in
            let poll = try await PollFinalizationTestSupport.seed(f)
            let before = try await f.local.loadConfirmed()
            let option = try PollFinalizationTestSupport.option(poll)
            let plan = try MovieNightPollFinalizationPlan(baseline: poll, selectedOptionID: option.id,
                actorID: f.member.id, actorName: f.member.name,
                memberIDs: Set(f.users.users.map(\.id)), ballots: [], now: PollFinalizationTestSupport.now)
            let accepted = await f.nights.finalizePoll(plan, authority: f.planningAuthority(), now: PollFinalizationTestSupport.now)
            #expect(accepted == .confirmed(plan.operationID))
            var stale = before
            let late = try PollTestSupport.ballot(poll: poll, memberID: f.member.id, decision: .yes)
            stale.pollBallotsByGroup[f.group] = [late]
            try await f.local.commitSnapshot(stale)
            let after = try await f.local.loadConfirmed()
            let current = try #require(after.pollsByGroup[f.group]?.first)
            let status = try current.status()
            let frozen = try current.finalizationPlan()
            #expect(status == .resolved && frozen == plan)
            #expect(frozen?.evaluation.usedBallotRevisions.isEmpty == true)
            let targets = after.eventsByGroup[f.group]?.filter { $0.id == plan.resultEvent.id }
            #expect(targets == [plan.resultEvent])
            #expect(after.pollFinalizations.count == 1)
        }
    }
}
