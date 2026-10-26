import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollFinalizationStoreTests {
    @Test func repeatedSubmissionAndRestartExposeExactlyOneResultWithAllAttendanceOpen() async throws {
        try await withPlanningFixture { f in
            let poll = try await PollFinalizationTestSupport.seed(f)
            let option = try PollFinalizationTestSupport.option(poll)
            try await PollFinalizationTestSupport.vote(f, poll: poll, optionID: option.id, decision: .yes)
            let plan = try makePlan(poll, fixture: f)
            let first = await f.nights.finalizePoll(plan, authority: f.planningAuthority(), now: PollFinalizationTestSupport.now)
            #expect(first == .confirmed(plan.operationID))
            let second = await f.nights.finalizePoll(plan, authority: f.planningAuthority(), now: PollFinalizationTestSupport.now)
            #expect(second == .confirmed(plan.operationID))
            let original = try await f.local.loadConfirmed()
            #expect(original.pollFinalizations.count == 1)
            let targets = original.eventsByGroup[f.group]?.filter { $0.id == poll.resultEventID }
            #expect(targets == [plan.resultEvent])
            let responses = original.responsesByGroup[f.group]?.filter { $0.eventId == poll.resultEventID } ?? []
            #expect(responses.isEmpty)
            let counts = MovieNightEffectiveResponses.counts(event: plan.resultEvent, responses: responses,
                members: Set(f.users.users.map(\.id)))
            #expect(counts.open == f.users.users.count && counts.accepted == 0 && counts.declined == 0)
            #expect(f.movies.movies == [f.watched] && f.movies.backlogMovies == [f.backlog])
            await f.restart()
            let repeated = await f.nights.finalizePoll(plan, authority: f.planningAuthority(), now: PollFinalizationTestSupport.now)
            #expect(repeated == .confirmed(plan.operationID))
            let restarted = try await f.local.loadConfirmed()
            let restartedTargets = restarted.eventsByGroup[f.group]?.filter { $0.id == poll.resultEventID }
            #expect(restartedTargets == [plan.resultEvent])
            #expect(restarted.pollFinalizations.count == 1)
            #expect(restarted.pollBallotsByGroup == original.pollBallotsByGroup)
        }
    }

    @Test func groupRoundTripWhileAdmissionWaitsCannotPublishLateSuccessOrCreateAResult() async throws {
        try await withPlanningFixture { f in
            let poll = try await PollFinalizationTestSupport.seed(f)
            let plan = try makePlan(poll, fixture: f)
            let authority = f.planningAuthority()
            let gate = SnapshotBuildTestGate()
            f.control.accessGate = gate
            let task = Task { await f.nights.finalizePoll(plan, authority: authority, now: PollFinalizationTestSupport.now) }
            try await dataSafetyEventually("Finalization must wait at the controlled write admission") { gate.isHolding }
            f.activate("completion-other")
            f.activate(f.group)
            gate.release()
            let result = await task.value
            #expect(result == .invalidContext)
            #expect(!authority.isCurrent)
            let saved = try await f.local.loadConfirmed()
            #expect(saved.eventsByGroup[f.group] == [f.event])
            let accepted = saved.pollFinalizations.filter { $0.id == plan.operationID }
            #expect(accepted.count <= 1)
        }
    }

    @Test func aSecondTapDuringAdmissionCannotCreateASecondOperationOrEvent() async throws {
        try await withPlanningFixture { f in
            let poll = try await PollFinalizationTestSupport.seed(f)
            let plan = try makePlan(poll, fixture: f)
            let gate = SnapshotBuildTestGate()
            f.control.accessGate = gate
            let first = Task { await f.nights.finalizePoll(plan, authority: f.planningAuthority(), now: PollFinalizationTestSupport.now) }
            try await dataSafetyEventually("First selection must hold the shared poll commit slot") { gate.isHolding }
            let repeated = await f.nights.finalizePoll(plan, authority: f.planningAuthority(), now: PollFinalizationTestSupport.now)
            if case .conflict = repeated {} else { Issue.record("A concurrent tap cannot take a second poll commit slot") }
            gate.release()
            let confirmed = await first.value
            #expect(confirmed == .confirmed(plan.operationID))
            let stored = try await f.local.loadConfirmed()
            #expect(stored.pollFinalizations.count == 1)
            let targets = stored.eventsByGroup[f.group]?.filter { $0.id == plan.resultEvent.id }
            #expect(targets == [plan.resultEvent])
        }
    }

    @Test func profileRoundTripWhileAdmissionWaitsCannotRegainOriginalRights() async throws {
        try await withPlanningFixture { f in
            let poll = try await PollFinalizationTestSupport.seed(f)
            let plan = try makePlan(poll, fixture: f)
            let authority = f.planningAuthority()
            let gate = SnapshotBuildTestGate()
            f.control.accessGate = gate
            let task = Task { await f.nights.finalizePoll(plan, authority: authority, now: PollFinalizationTestSupport.now) }
            try await dataSafetyEventually("Finalization must wait before a claim") { gate.isHolding }
            f.users.selectedUser = f.namesake
            f.users.selectedUser = f.member
            gate.release()
            let result = await task.value
            #expect(result == .invalidContext)
            #expect(!authority.isCurrent)
            let saved = try await f.local.loadConfirmed()
            #expect(saved.eventsByGroup[f.group] == [f.event])
        }
    }

    @Test func confirmedWritePermissionLossCannotFinalizeOrDiscardOriginalIntent() async throws {
        try await withPlanningFixture { f in
            let poll = try await PollFinalizationTestSupport.seed(f)
            let plan = try makePlan(poll, fixture: f)
            f.control.accessError = MovieNightPlanningError.permissionDenied
            let outcome = await f.nights.finalizePoll(plan, authority: f.planningAuthority(), now: PollFinalizationTestSupport.now)
            #expect(outcome == .permissionDenied)
            let saved = try await f.local.loadConfirmed()
            #expect(saved.eventsByGroup[f.group] == [f.event])
            #expect(saved.pollsByGroup[f.group]?.first == poll)
            #expect(f.movies.movies == [f.watched] && f.movies.backlogMovies == [f.backlog])
        }
    }

    @Test func acceptedClaimWithPendingEventDeliverySurvivesRestartInTheSameQueueSlot() async throws {
        try await withPlanningFixture { f in
            let poll = try await PollFinalizationTestSupport.seed(f)
            let plan = try makePlan(poll, fixture: f)
            let transport = FinalizationQueueTestTransport()
            transport.source = .init(poll: poll, ballots: [])
            let store = MovieNightStore(useCloud: false, persistence: f.local, defaults: f.resources.defaults,
                contextProvider: { f.movies.ratingWriteContext }, cloudWriter: transport,
                dirtyJournal: f.nightJournal, networkIsAvailable: { false }, finalizationCloud: transport)
            await store.initialLoadTask?.value
            store.activate(context: f.movies.ratingWriteContext)
            let accepted = await store.finalizePoll(plan, authority: f.planningAuthority(nights: store), now: PollFinalizationTestSupport.now)
            #expect(accepted == .acceptedPendingSync(plan.operationID))
            let disk = try await f.local.loadConfirmed()
            #expect(disk.pollFinalizations.first?.phase == .eventCommitted)
            #expect(disk.pollFinalizations.first?.cloudPending == true)
            let beforeRows = try f.nightJournal.entriesConfirmed(groupId: f.group)
            #expect(beforeRows.count == 1 && beforeRows.first?.finalizationPlan == plan)
            #expect(transport.delivered.isEmpty && transport.ordinaryBatchCount == 0)
            let restarted = MovieNightStore(useCloud: false, persistence: f.local, defaults: f.resources.defaults,
                contextProvider: { f.movies.ratingWriteContext }, cloudWriter: transport,
                dirtyJournal: f.nightJournal, networkIsAvailable: { false }, finalizationCloud: transport)
            await restarted.initialLoadTask?.value
            restarted.activate(context: f.movies.ratingWriteContext)
            let key = MovieNightEventQueueKey(groupId: f.group, eventId: plan.resultEvent.id)
            #expect(restarted.cloudSyncCoordinator?.pendingEventSaves[key]?.finalizationPlan == plan)
            let repeatResult = await restarted.finalizePoll(plan,
                authority: f.planningAuthority(nights: restarted), now: PollFinalizationTestSupport.now)
            #expect(repeatResult == .acceptedPendingSync(plan.operationID))
            let afterRows = try f.nightJournal.entriesConfirmed(groupId: f.group)
            #expect(afterRows == beforeRows)
            let after = try await f.local.loadConfirmed()
            let targets = after.eventsByGroup[f.group]?.filter { $0.id == plan.resultEvent.id }
            #expect(targets == [plan.resultEvent])
            #expect(after.pollFinalizations.count == 1)
            #expect(f.movies.movies == [f.watched] && f.movies.backlogMovies == [f.backlog])
            store.cloudSyncCoordinator?.cancelScheduledFlush()
            restarted.cloudSyncCoordinator?.cancelScheduledFlush()
            await store.flushPendingPersistence()
            await restarted.flushPendingPersistence()
        }
    }

    @Test func changedOrCancelledDisplayedSourceCannotBeFinalizedFromItsOldPlan() async throws {
        for cancel in [false, true] {
            try await withPlanningFixture { f in
                let poll = try await PollFinalizationTestSupport.seed(f)
                let plan = try makePlan(poll, fixture: f)
                let command: MovieNightPollCommand
                if cancel {
                    command = try .cancel(baseline: poll, now: PollFinalizationTestSupport.now)
                } else {
                    command = try .updateInformation(baseline: poll, title: "Später geänderter Titel",
                        note: "Die Auswahl muss zuerst neu geprüft werden", now: PollFinalizationTestSupport.now)
                }
                let edit = await f.nights.performPoll(command,
                    authority: f.planningAuthority(), now: PollFinalizationTestSupport.now)
                #expect(edit == .confirmed(command.id))
                let result = await f.nights.finalizePoll(plan, authority: f.planningAuthority(), now: PollFinalizationTestSupport.now)
                if case .conflict = result {} else { Issue.record("Changed or cancelled source needs a visible conflict") }
                let saved = try await f.local.loadConfirmed()
                #expect(saved.eventsByGroup[f.group] == [f.event])
            }
        }
    }

    @Test func finishedReplayPausesForAnEditedCompletedOrRemovedTargetWithoutResettingIt() async throws {
        for modification in 0..<3 {
            try await withPlanningFixture { f in
                let poll = try await PollFinalizationTestSupport.seed(f)
                let plan = try makePlan(poll, fixture: f)
                let first = await f.nights.finalizePoll(plan, authority: f.planningAuthority(), now: PollFinalizationTestSupport.now)
                #expect(first == .confirmed(plan.operationID))
                var current = try await f.local.loadConfirmed()
                var changed = plan.resultEvent
                if modification == 0 { changed.note = "Später bewusst bearbeitet" }
                if modification == 1 {
                    changed.completionPayload = .init(cloudString: "{\"schemaVersion\":904,\"preserved\":true}")
                }
                current.eventsByGroup[f.group]?.removeAll { $0.id == plan.resultEvent.id }
                if modification != 2 { current.eventsByGroup[f.group, default: []].append(changed) }
                try await f.local.writeVerified(current)
                f.nights.eventsByGroup = current.eventsByGroup
                let replay = await f.nights.finalizePoll(plan, authority: f.planningAuthority(), now: PollFinalizationTestSupport.now)
                if case .conflict = replay {} else { Issue.record("Finished replay must pause when its original target changed") }
                let saved = try await f.local.loadConfirmed()
                let target = saved.eventsByGroup[f.group]?.first { $0.id == plan.resultEvent.id }
                if modification == 2 { #expect(target == nil) }
                else { #expect(target == changed) }
                #expect(saved.pollFinalizations.count == 1)
                #expect(f.movies.movies == [f.watched] && f.movies.backlogMovies == [f.backlog])
            }
        }
    }

    private func makePlan(_ poll: MovieNightPoll, fixture f: CompletionWorkflowFixture) throws -> MovieNightPollFinalizationPlan {
        let option = try PollFinalizationTestSupport.option(poll)
        return try MovieNightPollFinalizationPlan(baseline: poll, selectedOptionID: option.id,
            actorID: f.member.id, actorName: f.member.name, memberIDs: Set(f.users.users.map(\.id)),
            ballots: f.nights.pollBallotsByGroup[f.group] ?? [], now: PollFinalizationTestSupport.now)
    }
}
