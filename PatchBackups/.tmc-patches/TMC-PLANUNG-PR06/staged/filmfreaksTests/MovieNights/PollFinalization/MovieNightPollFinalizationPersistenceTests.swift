import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollFinalizationPersistenceTests {
    @Test func everyConfirmedBoundarySurvivesRestartAndRepeatsWithOneStableEvent() async throws {
        try await withPlanningFixture { f in
            let poll = try await PollFinalizationTestSupport.seed(f, note: "Originale Notiz\nbleibt erhalten")
            let option = try PollFinalizationTestSupport.option(poll)
            try await PollFinalizationTestSupport.vote(f, poll: poll, optionID: option.id, decision: .maybe)
            let before = try await f.local.loadConfirmed()
            let plan = try makePlan(poll, fixture: f)
            let intent = try await commitIntent(plan, fixture: f)
            #expect(intent.record.phase == .intent)
            #expect(intent.snapshot.pollsByGroup[f.group]?.first == poll)
            #expect(intent.snapshot.eventsByGroup == before.eventsByGroup)
            #expect(intent.snapshot.responsesByGroup == before.responsesByGroup)
            let afterIntent = MovieNightLocalPersistence(baseDirectory: f.resources.rootURL.appendingPathComponent("nights"))
            let diskIntent = try await afterIntent.loadConfirmed()
            #expect(diskIntent.pollFinalizations.count == 1)
            #expect(diskIntent.pollFinalizations.first?.plan == plan)
            let claimedPoll = try plan.claimedPoll
            let claim = try await afterIntent.acceptFinalizationClaim(plan, poll: claimedPoll,
                permit: MovieNightCompletionPermit())
            #expect(claim.record.phase == .claimed)
            #expect(claim.snapshot.eventsByGroup == before.eventsByGroup)
            let afterClaim = MovieNightLocalPersistence(baseDirectory: f.resources.rootURL.appendingPathComponent("nights"))
            let eventCommit = try await afterClaim.commitFinalizationEvent(plan, cloudPending: true,
                permit: MovieNightCompletionPermit())
            #expect(eventCommit.record.phase == .eventCommitted && eventCommit.record.cloudPending)
            let afterEvent = MovieNightLocalPersistence(baseDirectory: f.resources.rootURL.appendingPathComponent("nights"))
            let repeatedEvent = try await afterEvent.commitFinalizationEvent(plan, cloudPending: false,
                permit: MovieNightCompletionPermit())
            #expect(repeatedEvent.record.cloudPending)
            let repeatedTargets = repeatedEvent.snapshot.eventsByGroup[f.group]?.filter { $0.id == plan.resultEvent.id }
            #expect(repeatedTargets?.count == 1)
            #expect(repeatedEvent.snapshot.responsesByGroup == before.responsesByGroup)
            let resolvedPoll = try plan.resolvedPoll(deliveryAttemptID: nil)
            let resolved = try await afterEvent.finishFinalization(plan, poll: resolvedPoll,
                permit: MovieNightCompletionPermit())
            #expect(resolved.record.phase == .resolved)
            let afterResolved = MovieNightLocalPersistence(baseDirectory: f.resources.rootURL.appendingPathComponent("nights"))
            let repeated = try await afterResolved.finishFinalization(plan, poll: resolvedPoll,
                permit: MovieNightCompletionPermit())
            #expect(repeated.snapshot.pollFinalizations.count == 1)
            #expect(repeated.snapshot.eventsByGroup[f.group]?.count == 2)
            let repeatedTarget = repeated.snapshot.eventsByGroup[f.group]?.first { $0.id == plan.resultEvent.id }
            #expect(repeatedTarget == plan.resultEvent)
            #expect(repeated.snapshot.pollBallotsByGroup == before.pollBallotsByGroup)
            #expect(repeated.snapshot.activityByGroup == before.activityByGroup)
            #expect(f.movies.movies == [f.watched] && f.movies.backlogMovies == [f.backlog])
            let ack = try await afterResolved.acknowledgeFinalizationEvent(groupID: f.group,
                operationID: plan.operationID)
            #expect(ack?.record.cloudPending == false)
        }
    }

    @Test func failedIntentWriteOrReadBackNeverCreatesAnEventAndExactRetryRecoversReceipt() async throws {
        try await withPlanningFixture { f in
            let poll = try await PollFinalizationTestSupport.seed(f)
            let plan = try makePlan(poll, fixture: f)
            f.files.failWrite("movieNights.json")
            await #expect(throws: CompletionWorkflowFaultAccess.Fault.write) {
                _ = try await commitIntent(plan, fixture: f)
            }
            let failedWrite = try await f.local.loadConfirmed()
            #expect(failedWrite.pollFinalizations.isEmpty)
            #expect(failedWrite.eventsByGroup[f.group] == [f.event])
            f.files.failWrite("movieNights.json", readBack: true)
            await #expect(throws: CompletionWorkflowFaultAccess.Fault.readBack) {
                _ = try await commitIntent(plan, fixture: f)
            }
            let recovered = try await commitIntent(plan, fixture: f)
            #expect(recovered.record.plan == plan && recovered.record.phase == .intent)
            #expect(recovered.snapshot.pollFinalizations.count == 1)
            #expect(recovered.snapshot.eventsByGroup[f.group] == [f.event])
        }
    }

    @Test func claimEventAndFinishReadBackFailuresResumeEachExactPhaseWithoutDuplication() async throws {
        try await withPlanningFixture { f in
            let poll = try await PollFinalizationTestSupport.seed(f)
            let plan = try makePlan(poll, fixture: f)
            _ = try await commitIntent(plan, fixture: f)
            let claim = try plan.claimedPoll
            f.files.failWrite("movieNights.json", readBack: true)
            await #expect(throws: CompletionWorkflowFaultAccess.Fault.readBack) {
                _ = try await f.local.acceptFinalizationClaim(plan, poll: claim,
                    permit: MovieNightCompletionPermit())
            }
            let confirmedClaim = try await f.local.acceptFinalizationClaim(plan, poll: claim,
                permit: MovieNightCompletionPermit())
            #expect(confirmedClaim.record.phase == .claimed)
            f.files.failWrite("movieNights.json", readBack: true)
            await #expect(throws: CompletionWorkflowFaultAccess.Fault.readBack) {
                _ = try await f.local.commitFinalizationEvent(plan, cloudPending: true,
                    permit: MovieNightCompletionPermit())
            }
            let confirmedEvent = try await f.local.commitFinalizationEvent(plan, cloudPending: true,
                permit: MovieNightCompletionPermit())
            #expect(confirmedEvent.record.phase == .eventCommitted)
            let resolved = try plan.resolvedPoll(deliveryAttemptID: nil)
            f.files.failWrite("movieNights.json", readBack: true)
            await #expect(throws: CompletionWorkflowFaultAccess.Fault.readBack) {
                _ = try await f.local.finishFinalization(plan, poll: resolved,
                    permit: MovieNightCompletionPermit())
            }
            let confirmedFinish = try await f.local.finishFinalization(plan, poll: resolved,
                permit: MovieNightCompletionPermit())
            #expect(confirmedFinish.record.phase == .resolved)
            #expect(confirmedFinish.snapshot.pollFinalizations.count == 1)
            let committedTargets = confirmedFinish.snapshot.eventsByGroup[f.group]?.filter { $0.id == plan.resultEvent.id }
            #expect(committedTargets?.count == 1)
        }
    }

    @Test func aSecondLocalSelectionAndForeignReservedEventAreRejectedWithoutOverwrite() async throws {
        try await withPlanningFixture { f in
            let poll = try await PollFinalizationTestSupport.seed(f)
            let plan = try makePlan(poll, fixture: f)
            let otherOption = try PollFinalizationTestSupport.option(poll, at: 1)
            let other = try MovieNightPollFinalizationPlan(baseline: poll,
                selectedOptionID: otherOption.id, actorID: f.member.id, actorName: f.member.name,
                memberIDs: Set(f.users.users.map(\.id)), ballots: [], now: PollFinalizationTestSupport.now)
            _ = try await commitIntent(plan, fixture: f)
            await #expect(throws: MovieNightPollError.conflict) {
                _ = try await commitIntent(other, fixture: f)
            }
            let claim = try plan.claimedPoll
            _ = try await f.local.acceptFinalizationClaim(plan, poll: claim,
                permit: MovieNightCompletionPermit())
            var snapshot = try await f.local.loadConfirmed()
            var collision = plan.resultEvent
            collision.note = "Fremdes Event darf nicht überschrieben werden"
            snapshot.eventsByGroup[f.group, default: []].append(collision)
            try await f.local.writeVerified(snapshot)
            await #expect(throws: MovieNightPollError.conflict) {
                _ = try await f.local.commitFinalizationEvent(plan, cloudPending: false,
                    permit: MovieNightCompletionPermit())
            }
            let stored = try await f.local.loadConfirmed()
            let storedCollision = stored.eventsByGroup[f.group]?.first { $0.id == collision.id }
            #expect(storedCollision == collision)
            #expect(stored.pollFinalizations.count == 1)
        }
    }

    @Test func editedCompletedAndMissingCommittedTargetsNeverReappearThroughOldReplay() async throws {
        for change in 0..<3 {
            try await withPlanningFixture { f in
                let poll = try await PollFinalizationTestSupport.seed(f)
                let plan = try makePlan(poll, fixture: f)
                _ = try await commitIntent(plan, fixture: f)
                let claim = try plan.claimedPoll
                _ = try await f.local.acceptFinalizationClaim(plan, poll: claim,
                    permit: MovieNightCompletionPermit())
                _ = try await f.local.commitFinalizationEvent(plan, cloudPending: false,
                    permit: MovieNightCompletionPermit())
                var snapshot = try await f.local.loadConfirmed()
                var changed = plan.resultEvent
                if change == 0 { changed.note = "Später bewusst geändert" }
                if change == 1 {
                    changed.completionPayload = .init(cloudString: "{\"schemaVersion\":912,\"opaqueCompletion\":true}")
                }
                snapshot.eventsByGroup[f.group]?.removeAll { $0.id == plan.resultEvent.id }
                if change != 2 { snapshot.eventsByGroup[f.group, default: []].append(changed) }
                try await f.local.writeVerified(snapshot)
                await #expect(throws: MovieNightPollError.conflict) {
                    _ = try await f.local.commitFinalizationEvent(plan, cloudPending: false,
                        permit: MovieNightCompletionPermit())
                }
                let stored = try await f.local.loadConfirmed()
                let target = stored.eventsByGroup[f.group]?.first { $0.id == plan.resultEvent.id }
                if change == 2 { #expect(target == nil) }
                else { #expect(target == changed) }
                #expect(stored.pollFinalizations.first?.phase == .eventCommitted)
            }
        }
    }

    @Test func invalidatedPermitAndRemovedPollCannotAdvanceAnAcceptedIntent() async throws {
        try await withPlanningFixture { f in
            let poll = try await PollFinalizationTestSupport.seed(f)
            let plan = try makePlan(poll, fixture: f)
            _ = try await commitIntent(plan, fixture: f)
            let invalid = MovieNightCompletionPermit()
            invalid.invalidate()
            let claim = try plan.claimedPoll
            await #expect(throws: MovieNightCompletionError.superseded) {
                _ = try await f.local.acceptFinalizationClaim(plan, poll: claim, permit: invalid)
            }
            var snapshot = try await f.local.loadConfirmed()
            snapshot.pollRemovedKeys.insert(MovieNightPollIdentity.pollRecordName(groupID: f.group, pollID: poll.id))
            snapshot.pollsByGroup[f.group] = []
            try await f.local.writeVerified(snapshot)
            await #expect(throws: MovieNightPollError.conflict) {
                _ = try await f.local.acceptFinalizationClaim(plan, poll: claim,
                    permit: MovieNightCompletionPermit())
            }
            let stored = try await f.local.loadConfirmed()
            #expect(stored.eventsByGroup[f.group] == [f.event])
            #expect(stored.pollFinalizations.first?.phase == .intent)
        }
    }

    private func makePlan(_ poll: MovieNightPoll, fixture f: CompletionWorkflowFixture) throws -> MovieNightPollFinalizationPlan {
        let option = try PollFinalizationTestSupport.option(poll)
        return try MovieNightPollFinalizationPlan(baseline: poll, selectedOptionID: option.id,
            actorID: f.member.id, actorName: f.member.name, memberIDs: Set(f.users.users.map(\.id)),
            ballots: f.nights.pollBallotsByGroup[f.group] ?? [], now: PollFinalizationTestSupport.now)
    }

    private func commitIntent(_ plan: MovieNightPollFinalizationPlan,
                              fixture f: CompletionWorkflowFixture) async throws -> MovieNightLocalPersistence.FinalizationReceipt {
        try await f.local.commitFinalizationIntent(plan,
            activationID: f.movies.ratingWriteContext.activationID,
            profileActivationID: f.users.groupActivationID, permit: MovieNightCompletionPermit())
    }
}
